-- Shared implementation of the approved Dong families. State is namespaced so
-- old saved counters remain available and never masquerade as the new progress.
return function(H,D,log,Counts)
 local M={specs={}}
 local function add(f,k,t) M.specs[f..':'..k]=t end
 local function game()return G and G.GAME or {} end
 local function cards(a,fn)return H.cards(a,fn)end
 local function count(a,fn)return #cards(a,fn)end
 local function jokers(fn)return count(G and G.jokers,function(v)return H.active(v)and(not fn or fn(v))end)end
 local function held(fn)return count(G and G.hand,fn)end
 local function deck(fn)return count(G and G.playing_cards,fn)end
 local function vouchers()local n=0;for _,v in pairs(game().used_vouchers or {})do if v then n=n+1 end end;return n end
 local function handsize()return G and G.hand and G.hand.config.card_limit or 0 end
 local function slots()return G and G.jokers and G.jokers.config and G.jokers.config.card_limit or 0 end
 local function debt()return math.max(0,-(game().dollars or 0))end
 local function cash()return math.max(0,game().dollars or 0)end
 local function wealth()local n=0;for _,v in ipairs(cards(G.jokers,H.active))do n=n+(v.sell_cost or 0)end;return n end
 local function plain(v)return v and not v.edition end
 local function queen(v)return H.rank(v)==12 and not H.stone(v)end
 local function king(v)return H.rank(v)==13 and not H.stone(v)end
 local function suit(v)return v and not H.stone(v) and v.base and v.base.suit end
 local function rank(v)local n=H.rank(v);return n and n>=2 and n<=10 and n or nil end
 local function key(v)return (H.center(v)or {}).key end
 local function typehand(v)local a=v and v.ability or {};local c=H.center(v)or {};return type(a.consumeable)=='table'and a.consumeable.hand_type or a.hand_type or (c.config or {}).hand_type end
 local function minhand()local n;for _,v in pairs(game().hands or {})do if v.visible~=false then local x=v.level or 1;if not n or x<n then n=x end end end;return n end
 local function rare(v)local r=(H.center(v)or {}).rarity;return r==3 or r=='Rare' or r=='rare'end
 local function nondiv(v)local c=H.center(v)or {};return c.set=='Joker' and not c.jfus_divine and c.rarity~='jfus_divine'end
 local function right(src,target)local found=false;local n=0;for _,v in ipairs(cards(G.jokers,H.active))do if found then n=n+1;if v==target then return true end end;if v==src then found=true end end;if target then return false end;return n end
 local function neighbors(v)return #H.adjacent(v)end
 local function distinct_rarity()local t={};local n=0;for _,v in ipairs(cards(G.jokers,H.active))do local r=(H.center(v)or {}).rarity;if r and not t[r]then t[r]=true;n=n+1 end end;return n end
 local function suitcount(c)local t={};local n=0;for _,v in ipairs(c.scoring_hand or {})do local k=suit(v);if k and not v.debuff and not t[k]then t[k]=true;n=n+1 end end;return n end
 local function allfive(c)return #(c.full_hand or {})==5 and #(c.scoring_hand or {})==5 end
 local function clean(c)return H.clean_event(c)end
 local function hand(c)return clean(c)and c.after end
 local function win(c)return H.boss_win(c)end
 local function round(c)return clean(c)and H.round_end(c)end
 local function start(c)return clean(c)and c.setting_blind end
 local function scored(c)return clean(c)and H.played(c)end
 local function discarded(c)return clean(c)and H.discard(c)end
 local function planet(c)return clean(c)and c.using_consumeable and H.is_planet(c.consumeable)end
 local function physical(c)return planet(c)and not(c.aij_retriggered_consumable or c.jfus_dong_replay)end
 local function spectral(c)return clean(c)and c.using_consumeable and (H.center(c.consumeable)or {}).set=='Spectral' and not c.aij_retriggered_consumable end
 local function last()return (game().current_round or {}).hands_left==0 end
 local function lastwin(c)return round(c)and last()end
 local function buy(c)return clean(c)and c.buying_card and c.card end
 local function shop(c)return clean(c)and c.ending_shop end
 local function skip(c)return clean(c)and c.skip_blind end
 local function ext(c)local t=c.tag_added;local d=type(t)=='table'and G.P_TAGS and G.P_TAGS[t.key];if not clean(c)or not d or d.mod or t.key=='tag_double'then return false end;for k,v in pairs(t)do if v and type(k)=='string'and k:match('^jfus_')then return false end end;return true end
 local function tick(s,k,n,step,fn)local old=s[k]or 0;s[k]=old+n;local a=math.floor(s[k]/step)-math.floor(old/step);for i=1,a do fn()end end
 local function grow(s,n)s.b=s.b+n end
 local function more(s,n)s.r=s.r+n end
 local function charge(s,n)s.q=s.q+n end
 local function progress(s,k,n,step,amount,field)tick(s,k,n,step,function()s[field or 'b']=s[field or 'b']+amount end)end
 local function high(s,k,n,step,fn)local x=math.floor(n/step);local old=s[k]or 0;if x>old then s[k]=x;for i=old+1,x do fn()end end end
 local function suits(s)local t={'Hearts','Diamonds','Clubs','Spades'};s.suit=t[math.min(4,1+math.floor(H.random('dong_suit')*4))]end
 local function action(c)return scored(c)or discarded(c)or hand(c)or (clean(c)and c.using_consumeable)end
 local function passive(t)return function()return t end end
 local function spec(n,name)for i=1,n do local p=H.pool('Spectral',function(v)return v.key~='c_soul' and v.key~='c_black_hole' and not v.hidden and not v.soul_set end);if #p>0 and H.queue_choice('Spectral',1,true,name)then G.GAME.jfus_choices[#G.GAME.jfus_choices].keys=p end end end
 local function owner(s,card) local a=card.ability.extra;if not a.uid then local g=game();g.jfus_dong_uid=(g.jfus_dong_uid or 0)+1;a.uid='dong:'..g.jfus_dong_uid end;G.GAME.jfus_choices[#G.GAME.jfus_choices].claim_owner=a.uid end
 local function wish(s,card)if H.queue_choice('Joker',1,true,'Deseo')then local e=G.GAME.jfus_choices[#G.GAME.jfus_choices];e.non_divine=true;owner(s,card)end end
 local function offer(s,card,rs,neg)if H.offer('Joker',rs,1,neg,'Recompensa')then owner(s,card)end end
 local function baseother(c)local n=0;for _,v in ipairs(c.full_hand or {})do if v~=c.other_card then n=n+(v.base and v.base.nominal or 0)end end;return n end
 local function stone(v)local d=G.P_CENTERS and G.P_CENTERS.m_stone;if d and v.set_ability and not H.stone(v)then local old=v.ability or {};v:set_ability(d);for k,x in pairs(old)do if type(k)=='string'and(k:match('^perma_')or k=='jfus_perma_reps')then v.ability[k]=x end end;return true end end
 local function convert(c)local t={};for _,v in ipairs(c.scoring_hand or {})do t[v]=true end;for _,v in ipairs(c.full_hand or {})do if not t[v]then stone(v)end end end
 local function no_draw()return cards(G.playing_cards,function(v)return not H.was_drawn(v)end)end
 local function repeat_card(c,n)if c.repetition and c.cardarea==G.play and c.other_card and not c.other_card.debuff then return {repetitions=math.min(20,n)}end end
 local function expire(s,c,card)if win(c)then s.life=math.max(0,s.life-1);if s.life<=0 then H.destroy({card})end end end
 local function lastchips(s,c)if start(c)then s.prev=500 end;if clean(c)and c.final_scoring_step and hand_chips then s.nextchips=hand_chips end;if hand(c)then s.prev=s.nextchips or s.prev end end
 local function recover(kind,n)local r=game().current_round or {};local resets=game().round_resets or {};local field=kind=='hands'and 'hands_left'or'discards_left';if r[field] and resets[kind] then H.adjust_round(kind,math.min(n,math.max(0,resets[kind]-r[field])))end end
 local function meta_hands(s,step,fn)for k,v in pairs(game().hands or {})do if v.visible~=false then high(s,'level_'..k,v.level or 1,step,fn)end end end
 local function F(k,t)add('f',k,t)end
 local function T(k,t)add('t',k,t)end
 F('dongfang',{r=5,rework_fixed=true,rework_collection=true})
 T('dongtong',{b=100,event=function(s,c)if start(c)then H.scale_boss(4)end;if win(c)then grow(s,10)end;if hand(c)then progress(s,'hands',1,25,5)end end})
 add('both','both',{r=3,b=0,rework_fixed=true})
 F('perkeo',{r=1,rework_fixed=true,fixed_param=true,init={p1_reps=1,p1_num=5,p1_den=10,p1_neg_num=1,p1_neg_den=20},event=function(s,c,card)if physical(c)then local p=c.consumeable;local n,den=s.p1_num or 5,s.p1_den or 10;if H.is_negative(p)then n,den=s.p1_neg_num or 1,s.p1_neg_den or 20 end;local yes;if SMODS.pseudorandom_probability then yes=SMODS.pseudorandom_probability(card,'jfus_dong_perkeo',n,den,'jfus_dong_perkeo')else yes=H.random('dong_perkeo')<n*(game().probabilities and game().probabilities.normal or 1)/den end;if yes then H.queue_negative_consumable('Planet',key(p),'jfus_dong_perkeo')end end end})
 F('caino',{event=function(s,c)if H.removed(c)and clean(c)then local n=H.faces(c.removed);charge(s,2*n);progress(s,'faces',n,20,1,'r')end end})
 T('caino',{event=function(s,c)if H.removed(c)and clean(c)then for i=1,H.faces(c.removed)do grow(s,5);tick(s,'faces',1,20,function()s.b=s.b*2 end)end end end})
 F('chicot',{event=function(s,c,card)if start(c)then H.disable_boss(card,c)end;if win(c)then more(s,1);charge(s,3)end end})
 T('chicot',{b=50,event=function(s,c,card)if start(c)then H.disable_boss(card,c);H.scale_boss(2)end;if win(c)then grow(s,25)end end})
 F('biancolleli',{event=function(s,c)if clean(c)and (hand(c)or planet(c)or start(c))then meta_hands(s,25,function()more(s,1)end)end end,reps=function(s,card,p)local h=typehand(p);local v=(game().hands or {})[h];return v and v.level==minhand()and 2 or 0 end})
 F('bizco',{reps=function()return math.floor(held()/5)end,event=function(s,c)if hand(c)then progress(s,'held',held(),100,1,'r')end end})
 T('bizco',{boost=function(s,src,target,c)return c and (c.individual or c.joker_main or c.other_joker)and 5*held()or 0 end,event=function(s,c)if hand(c)then progress(s,'held',held(),100,10)end end})
 F('borra',{event=function(s,c)if action(c)then progress(s,'actions',1,100,1,'r')end end})
 T('borra',{init={gain=10},event=function(s,c)if action(c)then tick(s,'actions',1,100,function()grow(s,s.gain);if s.actions%1000==0 then s.gain=s.gain*2 end end)end end})
 F('cairoli',{event=function(s,c)if skip(c)then charge(s,5);progress(s,'skips',1,5,1,'r')end end})
 T('cairoli',{init={gain=25},event=function(s,c)if skip(c)then grow(s,s.gain);tick(s,'skips',1,5,function()s.gain=s.gain*2 end)end end})
 F('colquhoun',{reps=function()return math.floor(cash()/100)end,event=function(s,c)if planet(c)then H.money(2);progress(s,'paid',2,500,1,'r')end end})
 F('coryat',{event=function(s,c)if buy(c)then progress(s,'buys',1,10,1,'r');if (H.center(c.card)or {}).set=='Voucher'then local k=key(c.card);if k and not s.seen[k]then s.seen[k]=true;progress(s,'vouchers',1,5,1,'slots')end end end;if shop(c)then H.random_spawn('Planet',1,true,'dong_coryat')end end,passive=function(s)return {shop_slots=s.slots}end})
 T('coryat',{event=function(s,c)if buy(c)then progress(s,'buys',1,10,10);s.slots=math.floor(s.buys/50)end end,passive=function(s)return {shop_slots=2+s.slots,boosters=1}end})
 F('dacosta',{reps=function(s,card)return neighbors(card)end,event=function(s,c,card)if planet(c)and neighbors(card)==2 then progress(s,'acts',1,10,1,'r')end end})
 T('dacosta',{init={extra=50},boost=function(s,src,target)for _,v in ipairs(H.adjacent(src))do if v==target then return s.extra end end;return 0 end,event=function(s,c,card)if hand(c)and neighbors(card)==2 then tick(s,'hands',1,25,function()grow(s,10);s.extra=s.extra+25 end)end end})
 F('dicky',{event=function(s,c)if round(c)then local n=#no_draw();charge(s,math.floor(n/5));progress(s,'undrawn',n,100,1,'r')end end})
 T('dicky',{event=function(s,c)if round(c)then local list=no_draw();local n=#list;progress(s,'undrawn',n,5,5);local new=math.floor(s.undrawn/100);for i=s.high+1,new do for _,v in ipairs(list)do H.buff_card(v,10,0,0)end end;s.high=new end end})
 F('hardy',{event=function(s,c)if scored(c)and H.enhanced(c.other_card)then progress(s,'scores',1,50,1,'r')end;if planet(c)then H.buff_deck(H.enhanced,5,1,0)end end})
 T('hardy',{boost=function(s,src,target,c)return c and c.individual and H.enhanced(c.other_card)and 25 or 0 end,event=function(s,c)if scored(c)and H.enhanced(c.other_card)then progress(s,'scores',1,50,10)end end})
 F('laurel',{reps=function()return math.floor(deck(H.enhanced)/10)end,event=function(s,c)if physical(c)then local p=H.pool('Enhanced',function(v)return v.key~='m_stone'end);local n=0;if #p>0 then for _,v in ipairs(H.pick(cards(G.playing_cards,function(x)return not H.enhanced(x)and not H.stone(x)end),3,'dong_laurel'))do local k=H.pick(p,1,'dong_laurel')[1];if v.set_ability and k then v:set_ability(G.P_CENTERS[k]);n=n+1 end end end;progress(s,'enhanced',n,20,1,'r')end end})
 T('laurel',{boost=function()return 5*deck(H.enhanced)end,event=function(s,c)if scored(c)and H.enhanced(c.other_card)then progress(s,'scores',1,100,10)end end})
 F('marceau',{event=function(s,c)if discarded(c)then tick(s,'discards',1,5,function()charge(s,2)end)end;if planet(c)then progress(s,'acts',1,20,1,'reps')end;if c.repetition and c.cardarea==G.hand and c.other_card and not c.other_card.debuff then return {repetitions=math.min(20,s.reps)}end end})
 T('marceau',{boost=function(s,src,target,c)return c and c.individual and c.cardarea==G.hand and 50 or 0 end,event=function(s,c)if discarded(c)then progress(s,'discards',1,50,10)end end})
 F('melpomene',{init={ratio=100},event=function(s,c)if planet(c)then s.ratio=s.ratio+10 end;if scored(c)and H.face(c.other_card)then progress(s,'scores',1,50,1,'r');local h=(game().hands or {})[c.scoring_name];if h then return {chips=h.chips*s.ratio/100,mult=h.mult*s.ratio/100}end end end})
 T('melpomene',{boost=function(s,src,target,c)return c and c.individual and H.face(c.other_card)and 50 or 0 end,event=function(s,c)if scored(c)and H.face(c.other_card)then progress(s,'scores',1,50,10)end end})
 F('pablillos',{event=function(s,c)if skip(c)then H.random_spawn('Planet',1,true,'dong_pablillos');H.random_tags(2,'dong_pablillos','jfus_dong_tag')end;if ext(c)then progress(s,'tags',1,10,1,'r')end end})
 T('pablillos',{event=function(s,c)if skip(c)then H.random_tags(2,'dong_pablillos','jfus_dong_tag')end;if ext(c)then progress(s,'tags',1,5,10)end end})
 F('pengelding',{reps=function()return math.floor(wealth()/50)end,event=function(s,c,card)if planet(c)then card.ability.extra_value=(card.ability.extra_value or 0)+2;if card.set_cost then card:set_cost()end end end})
 T('pengelding',{boost=function()return 10*math.floor(wealth()/50)end,event=function(s,c,card)if win(c)then card.ability.extra_value=(card.ability.extra_value or 0)+25;if card.set_cost then card:set_cost()end end end})
 F('servilius',{event=function(s,c)if ext(c)then charge(s,1)end;if win(c)then H.random_tags(2,'dong_servilius','jfus_dong_tag');more(s,1)end end})
 T('servilius',{event=function(s,c)if win(c)then H.random_tags(2,'dong_servilius','jfus_dong_tag');grow(s,15)end;if ext(c)then progress(s,'tags',1,10,10)end end})
 F('sommers',{init={levels=1},event=function(s,c,card)if planet(c)then progress(s,'acts',1,5,1,'levels')end;if hand(c)then progress(s,'hands',1,10,1,'r');H.level(c.scoring_name,s.levels,card)end end})
 T('sommers',{event=function(s,c,card)if hand(c)then H.level(c.scoring_name,1,card);meta_hands(s,25,function()grow(s,10)end)end end})
 local function first_discard(c)return clean(c)and c.pre_discard and not c.hook and #(c.full_hand or {})==1 and ((game().current_round or {}).discards_used or 0)==0 end
 F('thalia',{event=function(s,c)if first_discard(c)then H.buff_card(c.full_hand[1],0,0,1);charge(s,3);progress(s,'first',1,5,1,'r')end end})
 T('thalia',{event=function(s,c)if first_discard(c)then H.buff_card(c.full_hand[1],0,0,2);grow(s,15)end end})
 F('wamba',{reps=function()return distinct_rarity()end,event=function(s,c,card)if planet(c)then tick(s,'acts',1,20,function()offer(s,card,{1,1,2,2,3},true)end)end end,claim=function(s)progress(s,'claims',1,5,1,'r')end})
 F('xinmo',{reps=function()return math.floor(slots()/3)end,event=function(s,c)if clean(c)and (planet(c)or hand(c)or start(c))then meta_hands(s,100,function()s.slots=s.slots+1;more(s,1)end)end end,passive=function(s)return {joker_slots=s.slots}end})
 T('xinmo',{boost=function()return 10*slots()end,event=function(s,c)if win(c)then s.slots=s.slots+1 end end,passive=function(s)return {joker_slots=3+s.slots}end})
 F('bebe',{event=function(s,c)if start(c)then s.uses=0 end;if hand(c)then progress(s,'hands',1,10,1,'r')end;if physical(c)then tick(s,'uses',1,3,function()recover('hands',1)end)end end,passive=passive({hands=2})})
 T('bebe',{event=function(s,c)if hand(c)then progress(s,'hands',1,10,10)end;if round(c)then progress(s,'left',(game().current_round or {}).hands_left or 0,25,1,'handslots')end end,passive=function(s)return {hands=4+s.handslots}end})
 F('killigrew',{reps=function()return math.floor(vouchers()/2)end,event=function(s,c)if clean(c)then high(s,'high',vouchers(),5,function()more(s,1)end)end end})
 T('killigrew',{boost=function()return 15*vouchers()end,event=function(s,c)if clean(c)then high(s,'high',vouchers(),5,function()grow(s,25)end)end end})
 F('lavatch',{reps=function(s)return s.map[s.suit]or 0 end,event=function(s,c)if start(c)then suits(s)end;if scored(c)and suit(c.other_card)==s.suit then tick(s,'suit_'..s.suit,1,50,function()s.map[s.suit]=(s.map[s.suit]or 0)+1 end)end end})
 T('lavatch',{boost=function(s,src,target,c)return c and c.individual and suit(c.other_card)==s.suit and (50+(s.map[s.suit]or 0))or 0 end,event=function(s,c)if start(c)then suits(s)end;if scored(c)and suit(c.other_card)==s.suit then tick(s,'suit_'..s.suit,1,50,function()s.map[s.suit]=(s.map[s.suit]or 0)+10 end)end end})
 F('martellino',{event=function(s,c,card)if planet(c)then tick(s,'acts',1,25,function()wish(s,card)end)end end,claim=function(s)more(s,2)end})
 T('martellino',{event=function(s,c,card)if hand(c)then tick(s,'hands',1,50,function()wish(s,card)end)end end,claim=function(s)grow(s,25)end})
 F('nai_teh',{reps=function()return math.floor(handsize()/4)end,event=function(s,c)if win(c)then s.size=s.size+2 end end,passive=function(s)return {hand_size=2+s.size}end})
 T('nai_teh',{boost=function()return 5*handsize()end,event=function(s,c)if win(c)then s.size=s.size+2 end end,passive=function(s)return {hand_size=4+s.size}end})
 F('thomazina',{init={chips=10},event=function(s,c)if planet(c)then s.chips=s.chips+50 end;if scored(c)and rank(c.other_card)then progress(s,'rankpoints',rank(c.other_card),500,1,'r');return {chips=s.chips}end end})
 T('thomazina',{boost=function(s,src,target,c,k)return k=='chips'and 25 or 0 end,event=function(s,c)if scored(c)and rank(c.other_card)then progress(s,'rankpoints',rank(c.other_card),500,10)end end})
 F('touchstone',{event=function(s,c)if hand(c)then progress(s,'held',held(),100,1,'r')end;if physical(c)then progress(s,'uses',1,10,1,'size')end end,passive=function(s)return {hand_size=4+s.size}end})
 T('touchstone',{event=function(s,c)if hand(c)then progress(s,'held',held(),100,10);s.size=math.floor(s.held/250)end end,passive=function(s)return {hand_size=4+s.size}end})
 F('zerco',{event=function(s,c)if start(c)then s.first=false end;if scored(c)and not s.first then s.first=true;H.buff_card(c.other_card,0,0,2);charge(s,2);progress(s,'firsts',1,10,1,'r')end end})
 T('zerco',{event=function(s,c)if start(c)then s.first=false end;if scored(c)and not s.first then s.first=true;H.buff_card(c.other_card,50,10,2);grow(s,10)end end})
 F('angoulevent',{r=3,init={reps=2},event=function(s,c)if scored(c)then progress(s,'scores',1,500,1,'r')end;if physical(c)then progress(s,'uses',1,25,1,'reps')end;return repeat_card(c,s.reps)end})
 T('angoulevent',{init={reps=2},event=function(s,c)if scored(c)then progress(s,'scores',1,500,25);s.reps=2+math.floor(s.scores/1000)end;return repeat_card(c,s.reps)end})
 F('archy',{init={pay=5},event=function(s,c)if planet(c)then s.money=s.money+s.pay end;if shop(c)then local n=s.money;s.money=0;H.money(n);tick(s,'paid',n,500,function()more(s,1);s.pay=s.pay+1 end)end end})
 T('archy',{init={pay=50},event=function(s,c)if win(c)then s.pay=s.pay+25 end;if shop(c)then H.money(s.pay);progress(s,'paid',s.pay,500,10)end end})
 F('bluet',{r=0,rework_reps=function(card)local n=count(G and G.consumeables,function(v)return (H.center(v)or {}).set=='Spectral'end);return n*((card.ability.extra or {}).rw75_planet_reps or 1)end})
 T('bluet',{event=function(s,c)if start(c)then H.random_spawn('Spectral',2,true,'dong_bluet')end;if spectral(c)then progress(s,'spectrals',1,10,20)end end})
 F('dor',{reps=function()return last()and 2 or 0 end,event=function(s,c)if lastwin(c)then charge(s,5);progress(s,'wins',1,3,1,'r')end end})
 T('dor',{init={extra=100},boost=function(s,src,target,c)return c and last()and s.extra or 0 end,event=function(s,c)if lastwin(c)then grow(s,10);s.extra=s.extra+25 end end})
 F('eulenspiegel',{r=5,init={difficulty=1},event=function(s,c)if planet(c)then tick(s,'acts',1,10,function()s.difficulty=s.difficulty*.98 end)end;if win(c)then s.r=math.max(1,s.r-1)end;if physical(c)then progress(s,'uses',1,20,1,'r')end;if start(c)then H.scale_boss(s.difficulty)end end})
 T('eulenspiegel',{b=200,init={difficulty=4},event=function(s,c)if start(c)then H.scale_boss(s.difficulty)end;if hand(c)then progress(s,'hands',1,10,10)end;if win(c)then s.difficulty=math.max(1,s.difficulty/2);s.b=math.max(25,s.b*.8)end end})
 F('fantasio',{event=function(s,c)if hand(c)and suitcount(c)==4 then charge(s,2);progress(s,'four',1,10,1,'r')end end})
 T('fantasio',{boost=function(s,src,target,c)return c and 15*suitcount(c)or 0 end,event=function(s,c)if hand(c)and suitcount(c)==4 then progress(s,'four',1,10,15)end end})
 F('fortunato',{event=function(s,c)if physical(c)then for _,v in ipairs(H.pick(cards(G.playing_cards,function(x)return not H.enhanced(x)and not H.stone(x)end),2,'dong_fortunato'))do stone(v)end end;if scored(c)and H.stone(c.other_card)then tick(s,'scores',1,25,function()charge(s,2)end);if s.scores%100==0 then more(s,1)end end end})
 T('fortunato',{boost=function()return 5*deck(H.stone)end,event=function(s,c)if hand(c)then convert(c)end;if scored(c)and H.stone(c.other_card)then progress(s,'scores',1,100,10)end end})
 F('guillaume',{reps=function()return math.max(0,slots()-jokers())end,event=function(s,c)if win(c)and jokers()<5 then s.slots=s.slots+2;more(s,1)end end,passive=function(s)return {joker_slots=s.slots}end})
 T('guillaume',{boost=function()return 20*math.max(0,slots()-jokers())end,event=function(s,c)if win(c)and jokers()<5 then s.slots=s.slots+2;grow(s,10)end end,passive=function(s)return {joker_slots=s.slots}end})
 F('komar',{init={ratio=100},event=function(s,c)if planet(c)then s.ratio=s.ratio+10 end;if hand(c)and allfive(c)then progress(s,'five',1,10,1,'r')end;if scored(c)then return {chips=baseother(c)*s.ratio/100}end end})
 T('komar',{boost=function(s,src,target,c,k)return k=='chips'and c and allfive(c)and 50 or 0 end,event=function(s,c)if hand(c)and allfive(c)then progress(s,'five',1,10,10)end end})
 F('nedda',{reps=function()return math.floor(held(queen)/2)end,event=function(s,c)if hand(c)then progress(s,'queens',held(queen),50,1,'r')end end})
 T('nedda',{boost=function(s,src,target,c)return c and (c.individual or c.joker_main or c.other_joker)and 15*held(queen)or 0 end,event=function(s,c)if hand(c)then progress(s,'queens',held(queen),50,10)end end})
 F('nichola',{event=function(s,c)if planet(c)then H.buff_deck(queen,5,1,0)end;if scored(c)and queen(c.other_card)then tick(s,'scores',1,100,function()more(s,1);H.buff_deck(queen,0,0,1)end)end end})
 T('nichola',{boost=function()return 5*deck(queen)end,event=function(s,c)if start(c)then H.buff_deck(queen,25,5,0)end;if scored(c)and queen(c.other_card)then progress(s,'scores',1,100,10)end end})
 F('pipine',{event=function(s,c)if discarded(c)then tick(s,'discards',1,10,function()charge(s,1)end);if s.discards%100==0 then more(s,1)end end;if physical(c)then recover('discards',1)end end,passive=passive({discards=3})})
 T('pipine',{event=function(s,c)if discarded(c)then progress(s,'discards',1,25,10);s.discardslots=math.floor(s.discards/100)end end,passive=function(s)return {discards=5+s.discardslots}end})
 F('pompey',{reps=function(s,card)return right(card)end,event=function(s,c,card)if planet(c)and right(card)>0 then progress(s,'acts',1,20,1,'r')end end})
 T('pompey',{b=10,init={extra=50},boost=function(s,src,target)return target and right(src,target)and s.extra or 0 end,event=function(s,c)if win(c)then grow(s,10);tick(s,'bosses',1,3,function()s.extra=s.extra*2 end)end end})
 F('silvio',{event=function(s,c)if planet(c)then H.buff_deck(queen,0,5,0)end;if scored(c)and king(c.other_card)then progress(s,'kings',1,50,1,'r')end;if c.other_card and king(c.other_card)then return repeat_card(c,held(queen))end end})
 T('silvio',{boost=function(s,src,target,c)return c and c.individual and king(c.other_card)and 50 or 0 end,event=function(s,c)if scored(c)and king(c.other_card)then progress(s,'kings',1,100,10)end;if c.other_card and king(c.other_card)then return repeat_card(c,held(queen))end end})
 F('taillefer',{r=8,init={life=4},event=function(s,c,card)if physical(c)then tick(s,'uses',1,10,function()s.life=s.life+1;more(s,2)end)end;expire(s,c,card)end})
 T('taillefer',{b=300,init={life=4},event=function(s,c,card)if hand(c)then progress(s,'hands',1,10,25);if s.hands%100==0 then s.life=s.life+1;s.b=s.b*2 end end;expire(s,c,card)end})
 F('talhak',{event=function(s,c)if physical(c)then progress(s,'uses',1,10,1,'ritual')end;if win(c)then local n=math.min(10,s.ritual);spec(n,'Talhak');s.ritual=s.ritual-n end;if spectral(c)then more(s,1)end end})
 T('talhak',{event=function(s,c)if win(c)then spec(math.min(10,2+math.floor((s.spectrals or 0)/10)),'Talhak')end;if spectral(c)then s.spectrals=(s.spectrals or 0)+1;grow(s,10)end end})
 F('tarlton',{init={ratio=25,prev=0},reps=function(s,card,p)return math.floor((s.map[typehand(p)]or 0)/10)end,event=function(s,c)if start(c)then s.prev=0 end;if physical(c)then s.ratio=s.ratio+5 end;if c.joker_main and s.prev>0 then return {chips=s.prev}end;if clean(c)and c.final_scoring_step and hand_chips then s.nextchips=hand_chips*s.ratio/100 end;if hand(c)then s.prev=s.nextchips or s.prev;local k=c.scoring_name;if k then s.map[k]=(s.map[k]or 0)+1 end;progress(s,'hands',1,25,1,'r')end end})
 T('tarlton',{init={prev=500},boost=function(s,src,target,c)return c and (c.individual or c.joker_main or c.other_joker)and 10*math.floor(s.prev/1000)or 0 end,event=function(s,c)lastchips(s,c);if hand(c)then progress(s,'hands',1,25,10)end end})
 F('toto',{event=function(s,c)if ext(c)then H.duplicate_tag(c,2);progress(s,'tags',1,10,1,'r');if s.tags%5==0 then H.random_spawn('Planet',1,true,'dong_toto')end end end})
 T('toto',{event=function(s,c)if ext(c)then H.duplicate_tag(c,math.min(20,2+math.floor((s.tags or 0)/10)));s.tags=(s.tags or 0)+1;grow(s,5)end end})
 F('you_zhan',{reps=function()return math.floor(jokers(plain)/2)end,event=function(s,c)if physical(c)and plain(c.consumeable)and jokers(plain)==jokers()then progress(s,'uses',1,10,1,'r')end end})
 T('you_zhan',{init={extra=50},boost=function(s,src,target)return plain(target)and s.extra or 0 end,event=function(s,c)if win(c)and jokers(plain)==jokers()then grow(s,20);s.extra=s.extra+20 end end})
 F('triboulet',{event=function(s,c)if scored(c)and king(c.other_card)then tick(s,'kings',1,10,function()charge(s,1)end)elseif scored(c)and queen(c.other_card)then progress(s,'queens',1,50,1,'r')end;if scored(c)and (king(c.other_card)or queen(c.other_card))then return {xmult=2}end end})
 T('triboulet',{boost=function(s,src,target,c)return c and c.individual and (king(c.other_card)or queen(c.other_card))and s.b or 0 end,event=function(s,c)if scored(c)and (king(c.other_card)or queen(c.other_card))then progress(s,'scores',1,50,10)end end})
 F('yorick',{event=function(s,c)if discarded(c)then tick(s,'discards',1,5,function()charge(s,2)end);if s.discards%100==0 then more(s,1)end end end})
 T('yorick',{b=0,rework_percent=function()return 0 end})
 -- Guaranteed random Joker deliveries are separate from the choice UI, but use
 -- the same validated claim path and serializable owner identity.
 local function auto_reward(s,card,filter,origin)
  local p=H.pool('Joker',function(v)return not v.jfus_divine and not v.no_pool_flag and not v.no_doe and not v.demo and (not filter or filter(v))end);local k=H.pick(p,1,'dong_auto')[1];if not k then return false end
  local g=game();local a=card.ability.extra;if not a.uid then g.jfus_dong_uid=(g.jfus_dong_uid or 0)+1;a.uid='dong:'..g.jfus_dong_uid end
  g.jfus_dong_deliveries=g.jfus_dong_deliveries or {};g.jfus_dong_deliveries[#g.jfus_dong_deliveries+1]={set='Joker',keys={k},n=1,negative=true,non_divine=true,claim_owner=a.uid,origin=origin};return true
 end
 local function raritynum(r)return ({Common=1,Uncommon=2,Rare=3,Legendary=4,common=1,uncommon=2,rare=3,legendary=4})[r]or tonumber(r)or 0 end
 local function rarity_rewards(s,card,n)
  table.sort(s.credits,function(a,b)return raritynum(a)>raritynum(b)end);local made=0
  for i=1,math.min(n,#s.credits)do local r=s.credits[1];if not auto_reward(s,card,function(v)return v.rarity==r end,'jfus_rarity_spawn')then break end;table.remove(s.credits,1);made=made+1 end;return made
 end
 F('antonio',{event=function(s,c)if start(c)or (clean(c)and c.before)then s.current={}end;if scored(c)then local r=H.rank(c.other_card);if r then local k=tostring(r);s.current[k]=(s.current[k]or 0)+1;progress(s,'rank_'..k,1,100,1,'r')end end;if hand(c)then local best=0;local a={};for k,n in pairs(s.current)do if n>best then best=n;a={k}elseif n==best then a[#a+1]=k end end;table.sort(a);s.last_rank=tonumber(H.pick(a,1,'dong_antonio')[1])end;if planet(c)and s.last_rank then H.buff_deck(function(v)return H.rank(v)==s.last_rank end,0,1,0)end end})
 T('antonio',{event=function(s,c)if scored(c)then local r=H.rank(c.other_card);if r then tick(s,'rank_'..r,1,100,function()grow(s,10);H.buff_deck(function(v)return H.rank(v)==r end,2,1,0)end)end end end})
 F('bogdonoff',{reps=function()return math.floor(debt()/50)end,passive=passive({debt=100}),event=function(s,c)if planet(c)and debt()>0 then progress(s,'acts',1,10,1,'r')end end,finish=function(s,n)return 5*n end})
 T('bogdonoff',{b=10,init={limit=200},boost=function()return 25*math.floor(debt()/50)end,event=function(s,c)if win(c)and debt()>=50 then grow(s,10);s.limit=s.limit+50 end end,passive=function(s)return {debt=s.limit}end})
 F('bozo',{event=function(s,c,card)if planet(c)then tick(s,'acts',1,20,function()auto_reward(s,card,nil,'jfus_dong_bozo')end)end end,claim=function(s)more(s,1)end})
 T('bozo',{boost=function()return 5*jokers()end,event=function(s,c,card)if hand(c)then tick(s,'hands',1,20,function()auto_reward(s,card,nil,'jfus_dong_bozo')end)end end,claim=function(s)grow(s,10)end})
 F('gonella',{event=function(s,c)if physical(c)then local p=c.consumeable;local k=key(p);if not k then return end;if not s.seen[k]then s.seen[k]=true;progress(s,'distinct',1,10,1,'r')end;if not(p.ability or {}).jfus_dong_gonella then tick(s,'planet_'..k,1,3,function()local pool=H.pool('Planet',function(v)return v.key~=k end);for _,x in ipairs(H.pick(pool,2,'dong_gonella'))do H.queue_negative_consumable('Planet',x,'jfus_dong_gonella')end end)end end end})
 T('gonella',{event=function(s,c,card)if H.sold_joker(c)and nondiv(c.card)and plain(c.card)and not(c.card.ability or {}).jfus_dong_gonella then local r=H.center(c.card).rarity;auto_reward(s,card,function(v)return v.rarity==r end,'jfus_dong_gonella');progress(s,'sales',1,5,25)end end})
 F('saluto',{event=function(s,c,card)if planet(c)then tick(s,'acts',1,15,function()local rs={3,3,3};for i=1,math.min(7,s.legend)do rs[#rs+1]=4 end;offer(s,card,rs,true)end)end;if clean(c)then for k,v in pairs(game().hands or {})do if v.visible~=false and v.level>=100 and not s.seen[k]then s.seen[k]=true;s.legend=s.legend+1 end end end end,claim=function(s)more(s,1)end})
 T('saluto',{init={extra=75},boost=function(s,src,target)return rare(target)and s.extra or 0 end,event=function(s,c,card)if win(c)then offer(s,card,{3,3,3},true)end end,claim=function(s)grow(s,15);s.extra=s.extra+15 end})
 local price=passive({shop_nonlegend_nondiv_price=4})
 F('pace',{passive=price,event=function(s,c,card)if physical(c)then local k=key(c.consumeable);if k then s.seen[k]=true end;tick(s,'uses',1,5,function()local n=0;for _ in pairs(s.seen)do n=n+1 end;offer(s,card,{1,2,3},n==5);s.seen={}end)end end,claim=function(s)progress(s,'claims',1,5,1,'r')end})
 T('pace',{passive=price,event=function(s,c,card)if buy(c)and (H.center(c.card)or {}).set=='Joker'then tick(s,'buys',1,10,function()offer(s,card,{1,2,3},true)end)end end,claim=function(s)grow(s,20)end})
 F('pellesini',{event=function(s,c,card)if clean(c)and c.joker_type_destroyed and not c.selling_card then H.store_rarity(s,c)end;if physical(c)then s.uses=(s.uses or 0)+1 end;local n=rarity_rewards(s,card,math.floor((s.uses or 0)/5));s.uses=(s.uses or 0)-5*n end,claim=function(s)progress(s,'claims',1,3,1,'r')end})
 T('pellesini',{event=function(s,c,card)if clean(c)and c.joker_type_destroyed and not c.selling_card then H.store_rarity(s,c)end;if win(c)then rarity_rewards(s,card,10)end end,claim=function(s)grow(s,10)end})
 T('perkeo',{boost=function()return 10*count(G and G.consumeables,H.is_negative)end,event=function(s,c,card)if clean(c)and c.using_consumeable and not c.aij_retriggered_consumable and not c.jfus_dong_replay and H.is_negative(c.consumeable)then progress(s,'uses',1,10,10)end;if shop(c)then local p=H.pick(cards(G.consumeables,function(v)return H.consumable_key(v)~=nil end),1,'dong_perkeo')[1];if p then H.queue_negative_consumable((H.center(p)or {}).set,key(p),'jfus_dong_perkeo')end end end})
 T('biancolleli',{boost=function(s,src,target,c,k)local x=(k=='chips'or k=='mult'or k=='xmult')and 10*math.floor((s.hands or 0)/10)or 0;if c and c.scoring_hand and #c.scoring_hand==held()then return s.b+2*x end;return x end,event=function(s,c)if hand(c)then s.hands=(s.hands or 0)+1 end end})
 T('colquhoun',{boost=function()return 10*math.floor(cash()/100)end,earned=function(s,n)progress(s,'earned',n,500,10)end})
 T('wamba',{boost=function()return 15*distinct_rarity()end,acquire=function(s,card)if not s.baseline then for _,v in ipairs(cards(G.jokers))do local k=key(v);if k then s.seen[k]=true end end;s.baseline=true end end,observe=function(s,card)if not s.baseline then return end;for _,v in ipairs(cards(G.jokers,H.active))do local k=key(v);if k and not s.seen[k]then s.seen[k]=true;progress(s,'names',1,10,10)end end end})
 -- Definitions and shared state. Read-only state for tooltips never migrates a save.
 local function fresh(t)local s={r=t.r or 1,b=t.b or 25,q=0,slots=0,size=0,handslots=0,discardslots=0,high=0,reps=0,money=0,ritual=0,legend=0,map={},seen={},credits={},current={},suit='Hearts'};for k,v in pairs(t.init or {})do s[k]=v end;return s end
 function M.initial_state(d)return fresh(d.dong_spec)end
 local function state(t,outer,write)if type(outer)~='table'then return fresh(t)end;if type(outer.jfus_dong_v1)=='table'then return outer.jfus_dong_v1 end;local s=fresh(t);if write then outer.jfus_dong_v1=s end;return s end
 local function source(v)local d=D.by_key[key(v)];return d and d.dong_spec,d end
 local function isF(d)return d and (d.dong_family=='f'or d.dong_family=='both')end
 local function isT(d)return d and (d.dong_family=='t'or d.dong_family=='both')end
 local copy_batch
 local function dormant(s)return s.life~=nil and s.life<=0 end
 local function reps(t,s,card,p)if t.rework_reps then return t.rework_reps(card)end;if t.rework_fixed then return t.fixed_param and (s.p1_reps or t.r) or t.r end;if dormant(s)then return 0 end;return math.max(0,math.floor(s.r+s.q+(t.reps and t.reps(s,card,p)or 0)))end
 local function pct(t,s,src,target,c,k)if t.rework_percent then return t.rework_percent(c,k)end;if t.rework_fixed then return 0 end;if dormant(s)then return 0 end;return s.b+(t.boost and t.boost(s,src,target,c,k)or 0)end
 local function partner(d)
  local f,t='j_aij_dongfang','j_aij_dongtong';if (d.a==f and d.b==t)or(d.a==t and d.b==f)then return 'both','both'end
  local a,b=d.authored_a or d.a,d.authored_b or d.b;if a==f or b==f then return 'f',(a==f and b or a):gsub('^j_aij_',''):gsub('^j_','')end
  if a==t or b==t then return 't',(a==t and b or a):gsub('^j_aij_',''):gsub('^j_','')end
 end
 function M.apply(d,texts)
  local family,k=partner(d);local t=family and M.specs[family..':'..k];if not t then return false end
  d.dong_spec=t;d.dong_family=family;d.dong_partner=k;d.dong_text=texts[family..':'..k];if k=='dongfang'and family=='f'then d.name='Dongfang²'end
  d.calculate=function(outer,c,card)if c.blueprint or c.retrigger_joker then return end;return t.event and t.event(state(t,outer,true),c,card)end
  d.passive=t.passive and function(outer,card)return t.passive(state(t,outer,false),card)end or nil
  d.acquire=function(outer,card)local s=state(t,outer,true);if t.acquire then t.acquire(s,card)end end
  d.update=t.observe and function(outer,card)t.observe(state(t,outer,true),card)end or nil;d.observe_acquisitions=t.observe~=nil
  d.on_claim=t.claim and function(outer,new)t.claim(state(t,outer,true),new)end or nil
  d.observe=nil;d.actions=nil;d.protect=nil;d.live=nil;d.copy_reward=nil;d.copy_score=nil;D.blueprint.defs[d.id]=nil
  d.dong_copy=family~='t' or k=='pablillos' or k=='servilius' or k=='sommers' or k=='archy' or k=='bluet' or k=='angoulevent' or k=='silvio'
  return true
 end
 -- The copy can read the permanent reactivation count, but never borrow
 -- charges reserved for the next Planet or write back to the original state.
 local function copy_reps(t,s,card,p)
  if t.rework_reps then return t.rework_reps(card)end
  if t.rework_fixed then return t.fixed_param and (s.p1_reps or t.r) or t.r end
  if dormant(s)then return 0 end
  return math.max(0,math.floor(s.r+(t.reps and t.reps(s,card,p)or 0)))
 end
 function M.copy_effect(d,card,c)
  if not d.dong_copy or c.retrigger_joker then return end
  local t=d.dong_spec;local s=state(t,card.ability.extra,false)
  if dormant(s)and not t.rework_reps then return end
  local ctx={};for k,v in pairs(c)do ctx[k]=v end;ctx.blueprint=nil;ctx.blueprint_card=nil
  local k=d.dong_partner;local f=isF(d)
  if f and physical(ctx) and copy_batch and copy_batch.planet==c.consumeable then
   local n=copy_batch.base[card]
   if n and n>0 then copy_batch.sources[#copy_batch.sources+1]={n=n,done=0}end
  end
  if f then
   if k=='colquhoun' and planet(ctx)then H.money(2)end
   if k=='coryat' and shop(ctx)then H.random_spawn('Planet',1,true,'dong_coryat')end
   if k=='pablillos' and skip(ctx)then H.random_spawn('Planet',1,true,'dong_pablillos');H.random_tags(2,'dong_pablillos','jfus_dong_tag')end
   if k=='servilius' and win(ctx)then H.random_tags(2,'dong_servilius','jfus_dong_tag')end
   if k=='bluet' and start(ctx)then H.random_spawn('Spectral',((card.ability.extra or {}).rw75_spectrals or 1),true,'rw75_bluetfang')end
   if k=='sommers' and hand(ctx)then H.level(ctx.scoring_name,s.levels,card)end
   if k=='marceau' and ctx.repetition and ctx.cardarea==G.hand and ctx.other_card and not ctx.other_card.debuff then return {repetitions=math.min(20,s.reps)}end
   if k=='angoulevent'then return repeat_card(ctx,s.reps)end
   if k=='silvio' and ctx.other_card and king(ctx.other_card)then return repeat_card(ctx,held(queen))end
   if k=='melpomene' and scored(ctx)and H.face(ctx.other_card)then local h=(game().hands or {})[ctx.scoring_name];if h then return {chips=h.chips*s.ratio/100,mult=h.mult*s.ratio/100}end end
   if k=='thomazina' and scored(ctx)and rank(ctx.other_card)then return {chips=s.chips}end
   if k=='komar' and scored(ctx)then return {chips=baseother(ctx)*s.ratio/100}end
   if k=='tarlton' and ctx.joker_main and s.prev>0 then return {chips=s.prev}end
   if k=='triboulet' and scored(ctx)and (king(ctx.other_card)or queen(ctx.other_card))then return {xmult=2}end
  else
   if k=='pablillos' and skip(ctx)then H.random_tags(2,'dong_pablillos','jfus_dong_tag')end
   if k=='servilius' and win(ctx)then H.random_tags(2,'dong_servilius','jfus_dong_tag')end
   if k=='sommers' and hand(ctx)then H.level(ctx.scoring_name,1,card)end
   if k=='archy' and shop(ctx)then H.money(s.pay)end
   if k=='bluet' and start(ctx)then H.random_spawn('Spectral',2,true,'dong_bluet')end
   if k=='angoulevent'then return repeat_card(ctx,s.reps)end
   if k=='silvio' and ctx.other_card and king(ctx.other_card)then return repeat_card(ctx,held(queen))end
  end
 end
 function M.values(d,card)
  local t=d.dong_spec;local s=state(t,card and card.ability and card.ability.extra or d.state,false)
  local r=isF(d)and reps(t,s,card,nil)or 0;local b=isT(d)and pct(t,s,card,nil,nil,"mult")or 0
  local out={r,r+1,b};local details={}
  for _,k in ipairs({'acts','uses','hands','scores','discards','buys','tags','faces','paid','rankpoints','claims','queens','kings','undrawn','earned','skips','names','four','five','wins','first','firsts','spectrals','actions','held','distinct','q','life','limit','pay','money','reps','extra','gain','ratio','chips','difficulty','slots','size','handslots','discardslots','ritual'})do
   local n=s[k];if type(n)=='number'and(n~=0 or k=='life')then details[#details+1]=k..'='..tostring(n)end
  end
  return out,s,details
 end
 local labels={acts='Activaciones',uses='Planetas usados',hands='Manos jugadas',scores='Anotaciones',discards='Cartas descartadas',buys='Compras',tags='Etiquetas externas',faces='Figuras destruidas',paid='Dinero cobrado',rankpoints='Puntos de rango',claims='Premios recibidos',queens='Reinas',kings='Reyes',undrawn='Cartas sin robar',earned='Dinero de comodines',skips='Ciegas omitidas',names='Nombres distintos',four='Manos de cuatro palos',five='Manos de cinco cartas',wins='Victorias con última mano',first='Primeros descartes',firsts='Primeras cartas',spectrals='Espectrales usadas',actions='Acciones',held='Cartas en mano',distinct='Planetas distintos',q='Cargas para próximo Planeta',life='Jefes restantes',limit='Límite de deuda',pay='Pago',money='Dinero acumulado',reps='Reactivaciones de cartas',extra='Refuerzo adicional',gain='Ganancia por meta',ratio='Porcentaje',chips='Fichas',difficulty='Dificultad de jefe',slots='Espacios ganados',size='Tamaño de mano ganado',handslots='Manos ganadas',discardslots='Descartes ganados',ritual='Cargas rituales'}
 local thresholds={
  f={dongfang={acts=10},perkeo={},caino={faces=20},antonio={},bizco={held=100},bogdonoff={acts=10},borra={actions=100},bozo={acts=20},cairoli={skips=5},colquhoun={paid=500},coryat={buys=10,vouchers=5},dacosta={acts=10},dicky={undrawn=100},gonella={distinct=10},hardy={scores=50},laurel={enhanced=20},marceau={discards=5,acts=20},melpomene={scores=50},pablillos={tags=10},saluto={acts=15},sommers={hands=10,acts=5},thalia={first=5},wamba={acts=20,claims=5},bebe={hands=10,uses=3},lavatch={},martellino={acts=25},pace={uses=5,claims=5},thomazina={rankpoints=500},touchstone={held=100,uses=10},zerco={firsts=10},angoulevent={scores=500,uses=25},archy={paid=500},bluet={spectrals=10},dor={wins=3},eulenspiegel={acts=10,uses=20},fantasio={four=10},fortunato={scores=100},komar={five=10},nedda={queens=50},nichola={scores=100},pellesini={uses=5,claims=3},pipine={discards=100},pompey={acts=20},silvio={kings=50},taillefer={uses=10},talhak={uses=10},tarlton={hands=25},toto={tags=10},you_zhan={uses=10},triboulet={kings=10,queens=50},yorick={discards=100}},
  t={dongtong={hands=25},caino={faces=20},perkeo={uses=10},biancolleli={hands=10},bizco={held=100},borra={actions=100},triboulet={scores=50},yorick={discards=25},cairoli={skips=5},colquhoun={earned=500},coryat={buys=10},dacosta={hands=25},dicky={undrawn=5},gonella={sales=5},hardy={scores=50},laurel={scores=100},marceau={discards=50},melpomene={scores=50},pablillos={tags=5},servilius={tags=10},wamba={names=10},bebe={hands=10,left=25},martellino={hands=50},pace={buys=10},thomazina={rankpoints=500},touchstone={held=100},angoulevent={scores=500},archy={paid=500},bluet={spectrals=10},eulenspiegel={hands=10},fantasio={four=10},fortunato={scores=100},komar={five=10},nedda={queens=50},nichola={scores=100},pipine={discards=25},pompey={bosses=3},silvio={kings=100},taillefer={hands=10},talhak={spectrals=10},tarlton={hands=25},toto={tags=10},bozo={hands=20}},both={both={acts=10}}}
 labels.vouchers='Vales distintos';labels.enhanced='Cartas mejoradas';labels.sales='Ventas válidas';labels.left='Manos sobrantes';labels.bosses='Jefes'
 function M.copy_probability(card,s,negative)
  local n,den=s.p1_num or 5,s.p1_den or 10;if negative then n,den=s.p1_neg_num or 1,s.p1_neg_den or 20 end
  if SMODS and SMODS.get_probability_vars then local ok,a,b=pcall(SMODS.get_probability_vars,card,n,den,'jfus_dong_perkeo');if ok and a and b then n,den=a,b end else n=n*(game().probabilities and game().probabilities.normal or 1)end
  return string.format('%g de %g',n,den)
 end
 function M.rows(d,card)
  local vals,s=M.values(d,card);local out={};local function put(k,v,col)out[#out+1]={label=k,value=tostring(v),colour=col or 'attention'}end
  if isF(d)then put('Reactivaciones de Planeta',vals[1])end;if isT(d)then put('Potenciación',vals[3]..'%')end
  local order={'acts','uses','hands','scores','discards','buys','tags','faces','paid','rankpoints','claims','queens','kings','undrawn','earned','skips','names','four','five','wins','first','firsts','spectrals','actions','held','distinct','q','life','limit','pay','money','reps','extra','gain','ratio','chips','difficulty','slots','size','handslots','discardslots','ritual'}
  local goals=(thresholds[d.dong_family]or {})[d.dong_partner]or {};local shown={};for _,k in ipairs(order)do local n=s[k];local step=goals[k];if step then n=n or 0;put(labels[k],(n%step)..'/'..step..(n>=step and ' · '..n..' total'or''));shown[k]=true elseif type(n)=='number'and(n~=0 or k=='life')then put(labels[k],n,k=='money'and'money'or k=='chips'and'chips'or'attention')end end;local more={};for k in pairs(goals)do if not shown[k]then more[#more+1]=k end end;table.sort(more);for _,k in ipairs(more)do local n=s[k]or 0;put(labels[k],(n%goals[k])..'/'..goals[k])end
  if d.dong_family=='f' and d.dong_partner=='perkeo' then put('Probabilidad de copia',M.copy_probability(card,s),'green')end
  if d.dong_partner=='lavatch'then put('Palo seleccionado',({Hearts='Corazones',Diamonds='Diamantes',Clubs='Tréboles',Spades='Picas'})[s.suit]);for _,k in ipairs({'Hearts','Diamonds','Clubs','Spades'})do put(({Hearts='Corazones',Diamonds='Diamantes',Clubs='Tréboles',Spades='Picas'})[k],s.map[k]or 0)end end
  if #s.credits>0 then put('Cargas de rareza',#s.credits)end
  if d.dong_spec.passive then for k,v in pairs(d.dong_spec.passive(s,card))do if v~=0 then put(({hands='Manos por ronda',discards='Descartes por ronda',hand_size='Tamaño de mano',joker_slots='Espacios de comodín',shop_slots='Espacios de tienda',boosters='Espacios de paquetes',debt='Límite de deuda',shop_nonlegend_nondiv_price='Precio fijo'})[k]or k,v)end end end
  return out
 end
 -- Both native and fusion Dongtong share the same output boundary. Native AIJ
 -- may already have multiplied stored ability values; its marker prevents a
 -- second multiplication of that part. Divine recipe state is never rewritten.
 local keys={chips='chips',chip_mod='chips',chips_mod='chips',hand_chips='chips',mult='mult',mult_mod='mult',xmult='xmult',x_mult='xmult',Xmult_mod='xmult',xmult_mod='xmult',x_mult_mod='xmult',Xmult='xmult',xchips='xchips',x_chips='xchips',Xchip_mod='xchips',Xchips_mod='xchips',xchip_mod='xchips',xchips_mod='xchips',x_chips_mod='xchips',Xchips='xchips',dollars='dollars',dollar_mod='dollars',dollars_mod='dollars',p_dollars='dollars',repetitions='repetitions',retrigger_joker='repetitions',e_mult='emult',emult='emult',Emult_mod='emult',e_mult_mod='emult',e_chips='echips',echips='echips',Echip_mod='echips',Echips_mod='echips',ee_mult='eemult',eemult='eemult',EEmult_mod='eemult',ee_chips='eechips',eechips='eechips',EEchip_mod='eechips',hand_size='hand_size',hands='hands',discards='discards',level_up='levels'}
 function M.percent(target,c,k)
  if not(G and G.jokers and H.active(target))then return 0 end
  local n=0
  local dest=key(target)
  if dest~='j_aij_dongtong' and dest~='j_jfus_div_yorick_dongtong' and not source(target) then
   for i,v in ipairs(G.jokers.cards or {}) do
    if G.jokers.cards[i+1]==target and H.active(v) and key(v)=='j_jfus_div_yorick_dongtong' then
     n=n+(((v.ability.extra or {}).rw720 or {}).boost or 0)
    end
   end
  end
  for _,v in ipairs(cards(G.jokers,H.active))do if v~=target then local t,def=source(v);if t and isT(def)then n=n+pct(t,state(t,v.ability.extra,false),v,target,c,k)end end end;return n
 end
 function M.native_factor(target)
  local n=1;for _,v in ipairs(cards(G and G.jokers,H.active))do if v~=target and key(v)=='j_aij_dongtong'then n=n+1 end end;return n
 end
 -- One factor for gameplay and live descriptions; thresholds and IDs are not payouts.
 function M.factor_for(card,ctx,field)
  if not(G and H.active(card))then return 1 end
  return math.max(0,M.native_factor(card)+M.percent(card,ctx,field or 'mult')/100)
 end
 local function big_value(v)
  local t=type(v);return type(to_big)=='function' and (t=='table' or t=='cdata' or t=='userdata')
 end
 local discrete={repetitions=true,hands=true,discards=true,hand_size=true,joker_slots=true,shop_slots=true,boosters=true,vouchers=true,levels=true}
 function M.amount(card,ctx,field,v)
  if field=='repetitions' and Counts and type(v)~='number'then v=Counts.number(v) or v end
  if big_value(v) and not discrete[field]then
   local f=M.factor_for(card,ctx,field);if f==1 then return v end;local ok,result=pcall(function()if (field=='xmult'or field=='xchips'or field=='emult'or field=='echips')and v==to_big(1)then return v end;return v*f end);return ok and result or v
  end
  if type(v)~='number' or v~=v or v==math.huge or v==-math.huge then return v end
  if (field=='xmult'or field=='xchips'or field=='emult'or field=='echips')and v==1 then return v end
  local n=v*M.factor_for(card,ctx,field)
  if discrete[field]then n=n<0 and math.ceil(n)or math.floor(n)end
  return n
 end
 -- Only raw Studio parameters. Live variables already passed through amount().
 local rewards={
  p1_queens='repetitions',p1_skip_blind='repetitions',p1_skip_pack='repetitions',p1_percent='chips',p1_mult='mult',p1_chips='chips',p1_gain='permanent',p1_factor='factor',p1_matching='xmult',
  p1_cash='dollars',p1_perma_cash='dollars',p1_slots='joker_slots',p1_size='hand_size',
  p1_size_gain='hand_size',p1_hands='hands',p1_discards='discards',p1_reps='repetitions',
  p1_reps_gain='repetitions',p1_choices='repetitions',p1_blind_choices='repetitions',
  p1_boss_choices='repetitions',studio_chips='chips',studio_mult='mult',studio_reps='repetitions',
  studio_size='hand_size',studio_factor='factor',studio_tags='repetitions',
  studio_exp_gain='permanent',exponent='emult'
 }
 -- In compound powers only the final output is multiplied.
 local compound={laurel_fortunato=true,guillaume_pompey=true,coryat_killigrew=true,nedda_nichola=true,gonella_you_zhan=true}
 function M.parameter(card,id,k,v)
  if k=='p1_factor' and compound[id] then return v end
  local field=rewards[k]
  if k=='p1_base' then
   if id=='dinastia' then field='xmult'
   elseif id=='borra_angoulevent' or id=='yorick_pablillos' then field='repetitions' end
  elseif k=='p1_levels' and id~='dongfang_dongtong' then field='levels' end
  if field then
   local n=M.amount(card,nil,field,v)
   if n~=v then return n end
  end
  return v
 end
 function M.passive(card,values)
  if type(values)~='table'then return values end
  local out={};for k,v in pairs(values)do
   -- Fixed prices are costs, not an awarded bonus.
   out[k]=k:match('price')and v or M.amount(card,nil,k,v)
  end;return out
 end
 local frames={}
 function M.enter(card,context)frames[#frames+1]={card=card,context=context}end
 function M.leave()frames[#frames]=nil end
 -- Scale direct rewards, including those that never return a scoring table.
 local function wrap(name,fields)
  local old=H[name];if type(old)~='function'then return end
  H[name]=function(...)
   local frame=frames[#frames];if not frame then return old(...)end
   local a={n=select('#',...),...};for i,k in pairs(fields)do a[i]=M.amount(frame.card,frame.context,k,a[i])end
   return old((table.unpack or unpack)(a,1,a.n))
  end
 end
 -- These helpers receive counts, not progress or probability parameters.
 -- A batch can call spawn, which in turn queues a consumable. Scale
 -- only the outer call and never reroll the chance of earning it.
 local function generation(name,batch)
  local old=H[name];if not old then return end
  H[name]=function(...)
   local f=frames[#frames]
   if not f or f.generating then return old(...) end
   local a={n=select('#',...),...}
   local count=M.amount(f.card,f.context,'repetitions',batch and a[2] or 1)
   if batch then a[2]=count;count=1 end
   f.generating=true
   local result=false
   for i=1,count do
    local ok,v=pcall(old,(table.unpack or unpack)(a,1,a.n))
    if not ok then f.generating=nil;error(v,0) end
    result=v or result
   end
   f.generating=nil
   return result
  end
 end
 generation('random_spawn',true)
 generation('spawn')
 generation('queue_negative_consumable')
 wrap('queue_choice',{[2]='repetitions'})
 wrap('exponent',{[1]='emult'});wrap('money',{[1]='dollars'});local old_buff=H.buff;H.buff=function(v,k,n)local frame=frames[#frames];if frame then n=M.amount(frame.card,frame.context,({perma_bonus='chips',perma_mult='mult',perma_x_mult='permanent',jfus_perma_reps='repetitions'})[k]or'permanent',n)end;return old_buff(v,k,n)end;wrap('buff_rank',{[2]='permanent'});wrap('level',{[2]='levels'});wrap('level_planet',{[2]='levels'});wrap('adjust_round',{[2]='hands'});wrap('tag',{[2]='repetitions'})
 -- Ordinary Jokers expose their mutable numerical parameters in center.config.
 -- Keep the extra ratio separate from AIJ's own native Dongtong marker.
 local excluded={charges=true,charge=true,goal=true,threshold=true,cooldown=true,remaining=true,step=true,limit=true,denominator=true,odds=true,cost=true,price=true,uses=true,current=true,id=true,uid=true,rarity=true,extra_value=true,card_limit=true,order=true,rank=true,suit=true,nominal=true,playing_card=true,jest_applied=true,jest_value_int_memory=true,has_been_rerolled_data=true,counter=true,progress=true,hands_played=true,discards_used=true,current_round=true,rounds_played=true,rounds_elapsed=true,uses_so_far=true}
 local function numeric_paths(base,a,out,seen)
  if type(base)~='table'or type(a)~='table'or base==a or seen[a]then return end;seen[a]=true
  for k,b in pairs(base)do if not excluded[k] and not(type(k)=='string'and k:match('^jfus_'))then
   local v=a[k];if type(b)=='number'and type(v)=='number'and v==v and math.abs(v)<math.huge and not((k=='x_mult'or k=='x_chips')and b==1 and v==1)then out[#out+1]={a,k}
   elseif type(b)=='table'and type(v)=='table'and not getmetatable(v)then numeric_paths(b,v,out,seen)end
  end end
 end
 local syncing=setmetatable({},{__mode='k'})
 function M.sync_ability(card)
  local center=H.center(card);local a=card and card.ability
  if not center or center.jfus_divine or center.key=='j_aij_dongtong'or type(a)~='table'or syncing[card]then return end
  if center.set~='Joker'and a.set~='Joker'then return end
  local applied=type(a.jest_applied)=='table'and a.jest_applied or {};local old=applied.jfus_dong_ratio or 1
  local marker=type(a.jest_applied)=='table'and a.jest_applied.j_aij_dongtong or 0
  local nr=type(marker)=='number'and math.max(1,1+marker)or 1
  local want=H.active(card)and M.factor_for(card,nil,'mult')/nr or 1
  if want<=0 or want==old then return end
  local paths={};numeric_paths(center.config,a,paths,{})
  if #paths==0 then return end
  local ratio=want/old
  -- Passive callbacks need to see the old values on removal and new values on re-add.
  local attached=card.added_to_deck and not card.debuff and type(card.remove_from_deck)=='function'and type(card.add_to_deck)=='function'
  syncing[card]=true
  local ok,err=pcall(function()
   if attached then card:remove_from_deck(true)end
   for _,path in ipairs(paths)do local t,k=path[1],path[2];t[k]=t[k]*ratio end
   a.jest_applied=type(a.jest_applied)=='table'and a.jest_applied or {};a.jest_applied.jfus_dong_ratio=want~=1 and want or nil
   if attached then card:add_to_deck(true)end
  end)
  syncing[card]=nil;if not ok and log then log('Dongtong sync: '..tostring(err))end
 end
 function M.sync_abilities()
  for _,card in ipairs(G and G.jokers and G.jokers.cards or {})do M.sync_ability(card)end
 end
 -- Only scale values representing an effect. Real counters, ranks, thresholds,
 -- inventory counts and costs are not fictional boosted statistics.
 function M.row(card,row)
  local label=row.label:lower();local v=row.value
  -- This coefficient is multiplied within the debt formula; only its final output is boosted.
  if row.label=='Factor por $50' then return row end
  if label:find('cargas',1,true) or label:find('progreso',1,true) or label:find('meta ',1,true) then return row end
  if type(v)~='string'or v:find('/',1,true)or label:find('precio',1,true)or label=='deuda actual'or label=='patrimonio'or label:find('potenciación',1,true)then return row end
  local pre,num,post=v:match('^([+%-$Xx%^]*)(%d+[,.]?%d*)(%%?)$')
  if row.raw~=nil and (type(row.raw)=='number' or big_value(row.raw))then pre=row.prefix or '';post=row.suffix or '';num=row.raw elseif not num then return row end
  local field
  if pre:find('^',1,true)or label:find('exponente',1,true)then field='emult'
  elseif pre:find('X',1,true)or pre:find('x',1,true)or label:find('factor',1,true)or label:find('xmulti',1,true)then field=row.colour=='chips'and'xchips'or'xmult'
  elseif label:find('reactivaci',1,true)or label:find('repetici',1,true)then field='repetitions'
  elseif label:find('espacio',1,true)then field='joker_slots'
  elseif label:find('tamaño de mano',1,true)then field='hand_size'
  elseif label:find('manos por ronda',1,true)then field='hands'
  elseif label:find('descartes por ronda',1,true)then field='discards'
  elseif label:find('nivel',1,true)then field='levels'
  elseif label:find('límite de deuda',1,true)then field='debt'
  elseif row.colour=='chips'or row.colour=='mult' then field=row.colour
  elseif row.colour=='money'and (label:find('por ',1,true)or label:find('pago',1,true)or label:find('pendiente',1,true)or label:find('cancelada',1,true))then field='dollars'end
  if not field then return row end
  local n=type(num)=='string'and tonumber((num:gsub(',','.')))or num;if not n then return row end
  local scaled=M.amount(card,nil,field,n);if scaled==n then return row end
  local str;if type(scaled)=='number'and math.abs(scaled)<1e9 then str=string.format('%.6f',scaled):gsub('0+$',''):gsub('%.$',''):gsub('%.',',') elseif type(number_format)=='function'then local ok,r=pcall(number_format,scaled);str=ok and r~=nil and tostring(r):match('%S') and tostring(r) or tostring(scaled)else str=tostring(scaled)end
  return {label=row.label,value=pre..str..post,colour=row.colour}
 end
 local last_effects=setmetatable({},{__mode='k'})
 function M.last_effects(target)return last_effects[target] or {}end
 local function validnum(v)return type(v)=='number'and v==v and v~=math.huge and v~=-math.huge or big_value(v) end
 local function neutral(v,field)
  local x=(field=='xmult'or field=='xchips'or field=='emult'or field=='echips'or field=='eemult'or field=='eechips')and 1 or 0
  if type(v)=='number'then return v==x end
  local ok,same=pcall(function()return v==to_big(x)end);return ok and same
 end
 -- AIJ's marker can say a card has been scaled while a mod has restored a
 -- particular multiplier to its unscaled configuration. Detect that explicit
 -- case rather than silently treating the untouched multiplier as boosted.
 local function same(a,b)
  if a==b then return true end
  if (type(a)=='number' and big_value(b)) or (big_value(a) and type(b)=='number') then
   local ok,r=pcall(function()return to_big(a)==to_big(b)end);return ok and r
  end
  return false
 end
 local function effect_ratio(target,field,amount,nr)
  if nr<=1 then return nr end
  local base=(H.center(target)or {}).config;local ability=target.ability
  local function unchanged(b,a,depth)
   if type(b)~='table'or type(a)~='table'or depth>6 then return false end
   for k,v in pairs(b)do local cur=a[k]
    if keys[k]==field and validnum(v)and validnum(cur)and same(v,cur)and same(cur,amount)then return true end
    if k=='extra'and type(v)=='number'and validnum(cur)and same(v,cur)and same(cur,amount)then return true end
    if k=='extra'and type(v)=='table'and unchanged(v,cur,depth+1)then return true end
   end
   return false
  end
  return unchanged(base,ability,0)and 1 or nr
 end
 function M.boost(e,c,target,native_ratio,is_copy)
  if type(e)~='table'or not c or (c.blueprint and not is_copy) or not (G and H.active(target))then return e end
  local nf=M.native_factor(target);local nr=type(native_ratio)=='number'and native_ratio>=1 and native_ratio or 1
  local function scale(t,seen)
   if seen[t]then return seen[t]end;local out={};seen[t]=out
   for k,v in pairs(t)do
    local field=keys[k];out[k]=v
    if k=='repetitions' and Counts and type(v)~='number'then local n=Counts.number(v);if n then v=math.floor(n);out[k]=v end end
    if field and validnum(v)and not neutral(v,field)and (field~='dollars'or type(v)~='number'or v>0)and not((c.final_scoring_step or t.jfus_rw74_exponent) and field=='mult')then
     -- Final additive Multi can encode an exponent (mult^e - mult). Leave
     -- that delta intact; explicit XMulti and XFichas remain supported.
     local factor=(nf+M.percent(target,c,field)/100)/effect_ratio(target,field,v,nr)
     if factor~=1 then local ok,r=pcall(function()return v*factor end);if ok and r~=nil then
      out[k]=discrete[field] and type(r)=='number' and math.floor(r) or r
      if not is_copy and (c.joker_main or c.individual or c.other_joker or c.final_scoring_step)and (field=='xmult'or field=='xchips')then
       local last=last_effects[target]or {};last_effects[target]=last;last[field]={base=v,value=r}
      end
     end end
    elseif (k=='extra'or k=='jokers')and type(v)=='table'then out[k]=scale(v,seen)end
   end
   return out
  end
  return scale(e,{})
 end
 local function pack(...)return {n=select('#',...),...}end
 local unpacker=table.unpack or unpack
 local running=setmetatable({},{__mode='k'})
 local function copy(t)local o={};for k,v in pairs(t)do o[k]=v end;return o end
 local function native_ratio(card)
  local center=H.center(card);if center and center.jfus_divine then return 1 end
  local a=card.ability or {};local marker=type(a.jest_applied)=='table'and a.jest_applied.j_aij_dongtong
  return (type(marker)=='number'and marker>=0 and 1+marker or 1)*(type(a.jest_applied)=='table'and a.jest_applied.jfus_dong_ratio or 1)
 end
 function M.install()
  if M.installed then if G and G.P_CENTERS and G.P_CENTERS.j_aij_dongfang then G.P_CENTERS.j_aij_dongfang.blueprint_compat=true end;return false end
  if not(SMODS and type(SMODS.calculate_context)=='function'and Card and Card.calculate_joker)then return false end
  M.installed=true
  if G and G.P_CENTERS and G.P_CENTERS.j_aij_dongfang then G.P_CENTERS.j_aij_dongfang.blueprint_compat=true end
  local calc=SMODS.calculate_context
  SMODS.calculate_context=function(ctx,...)
   if ctx and ctx.using_consumeable and running[ctx.consumeable]then
    local card=ctx.consumeable;local phase=running[card]
    -- Forward a genuine external retrigger requested by a listener, but do
    -- not start another Dongfang batch or duplicate the context emitted by
    -- our own Card:use_consumeable call.
    if phase=='notify'then
     local nested=copy(ctx);nested.jfus_dong_managed=true;nested.jfus_dong_replay=true
     local args=pack(...);running[card]='nested'
     local result=pack(pcall(calc,nested,unpacker(args,1,args.n)));running[card]=phase
     if not result[1]then error(result[2],0)end
     return unpacker(result,2,result.n)
    end
    return
   end
   if ctx and G and G.GAME and G.jokers and not ctx.blueprint and not ctx.retrigger_joker then
    local function count_id(id)local n=0;for _,v in ipairs(cards(G.jokers,H.active))do if key(v)=='j_jfus_div_'..id then n=n+1 end end;return n end
    if ctx.final_scoring_step and count_id('biancolleli_biancolleli')>0 and not ctx.jfus_rw_balance then
     local result=pack(calc(ctx,...))
     if hand_chips~=nil and mult~=nil then
      local v=hand_chips>mult and hand_chips or mult
      local pars=SMODS.Scoring_Parameters
      if pars and pars.chips and pars.mult and type(pars.chips.modify)=='function' and type(pars.mult.modify)=='function'then
       if hand_chips<v then pars.chips:modify(v-hand_chips)end;if mult<v then pars.mult:modify(v-mult)end
      else
       hand_chips=type(mod_chips)=='function'and mod_chips(v)or v;mult=type(mod_mult)=='function'and mod_mult(v)or v
       if type(update_hand_text)=='function'then update_hand_text({delay=0},{chips=hand_chips,mult=mult})end
      end
     end
     return unpacker(result,1,result.n)
    end
   end
   if not(ctx and physical(ctx)and G and G.GAME and G.jokers)then return calc(ctx,...)end
   local p=ctx.consumeable;local center=H.center(p)
   -- All registered Planet centers, including custom use functions. Calling the
   -- actual Card method preserves Steamodded/AIJ/custom effect hooks.
   local function bulk(v)return v==true or type(v)=='number'and v>1 end
   if not(center and type(p.use_consumeable)=='function')or bulk(ctx.bulk)or bulk(ctx.bulk_use)or bulk(ctx.bulk_count)then return calc(ctx,...)end
   local sources={};local base={};local collection=false
   for _,v in ipairs(cards(G.jokers,H.active))do
    local t,d=source(v)
    if t and isF(d)then if t.rework_collection then collection=true end;local st=state(t,v.ability.extra,true);base[v]=M.amount(v,ctx,'repetitions',copy_reps(t,st,v,p));sources[#sources+1]={s=st,t=t,n=M.amount(v,ctx,'repetitions',reps(t,st,v,p)),done=0,q=st.q}
    elseif key(v)=='j_aij_dongfang'then local n=(v.ability.extra or {}).triggers or 0;if type(n)=='number'and n==n and n<math.huge then base[v]=math.max(0,math.floor(n));sources[#sources+1]={n=base[v],done=0}end end
   end
   if #sources==0 then return calc(ctx,...)end
   local args=pack(...);local original=copy(ctx);original.jfus_dong_managed=true;original.jfus_planet_activation=true;original.jfus_dong_activation_index=1
   original.area=ctx.area or ctx.from_area;original.from_area=ctx.from_area or ctx.area
   local result
   running[p]='notify'
   local prior_batch=copy_batch;copy_batch={planet=p,base=base,sources=sources}
   local ok,err=pcall(function()
    result=pack(calc(copy(original),unpacker(args,1,args.n)))
    copy_batch=prior_batch
    local index=1;local repayment=0
    for _,v in ipairs(sources)do
     for i=1,v.n do
      if p.removed or H.center(p)~=center then break end
      if type(p.can_use_consumeable)=='function'and not p:can_use_consumeable(true,true)then break end
      local replay=copy(original);replay.aij_retriggered_consumable=true;replay.jfus_dong_replay=true;replay.jfus_dong_activation_index=index+1
      -- Match AIJ's actual retrigger sequence: notify every listening mod,
      -- then execute the card's own effect, without a second physical use.
      running[p]='notify';calc(replay,unpacker(args,1,args.n));running[p]='effect';p:use_consumeable(original.area);index=index+1;v.done=v.done+1
     end
     if v.s then v.s.q=math.max(0,v.s.q-math.min(v.q,v.done))end
     if v.t and v.t.finish then repayment=repayment+(v.t.finish(v.s,v.done)or 0)end
    end
    if collection then
     local seen={[center.key]=true};local inventory={};for _,v in ipairs(cards(G.consumeables,H.is_planet))do inventory[#inventory+1]=v end
     for _,other in ipairs(inventory)do
      local oc=H.center(other);local k=oc and oc.key
      if k and not seen[k] and H.live(other) and type(other.use_consumeable)=='function' and (type(other.can_use_consumeable)~='function' or other:can_use_consumeable(true,true))then
       seen[k]=true;local replay=copy(original);replay.consumeable=other;replay.area=other.area or G.consumeables;replay.from_area=replay.area;replay.aij_retriggered_consumable=true;replay.jfus_dong_replay=true;replay.jfus_rw_collection=true;replay.jfus_dong_activation_index=1
       local previous=running[other];running[other]='notify'
       local success,failure=pcall(function()calc(replay,unpacker(args,1,args.n));running[other]='effect';other:use_consumeable(replay.area)end)
       running[other]=previous;if not success then error(failure,0)end
      end
     end
    end
    if repayment>0 then H.money(math.min(debt(),repayment))end
   end)
   running[p]=nil;copy_batch=prior_batch;if not ok then error(err,0)end
   return unpacker(result,1,result.n)
  end
  local prev=Card.calculate_joker
  local evaluating={}
  Card.calculate_joker=function(self,c,...)
   if c and c.blueprint and key(self)=='j_aij_dongfang' then
    -- AIJ originally blocks Blueprint. In the managed Planet batch a copy
    -- adds only another activation source, never a recursive physical use.
    if copy_batch and copy_batch.planet==c.consumeable and c.using_consumeable and not c.aij_retriggered_consumable and not c.retrigger_joker and not c.no_blueprint and H.active(self)then
     local n=copy_batch.base[self];if n and n>0 then copy_batch.sources[#copy_batch.sources+1]={n=n,done=0}end
    end
    return
   end
   local args=pack(...);evaluating[#evaluating+1]={card=self,context=c}
   local result=pack(pcall(prev,self,c,unpacker(args,1,args.n)));evaluating[#evaluating]=nil
   if not result[1]then error(result[2],0)end
   local e=result[2];local center=H.center(self)
   -- Divine centers use the same function directly in registry.lua; do not
   -- reapply it here. Other cards (including native Jokers) use this route.
   if center and not center.jfus_divine and G and H.active(self)then e=M.boost(e,c,self,native_ratio(self));result[2]=e end
   if type(e)=='table'and not(c and c.blueprint)and G and H.active(self)then
    local money=e.dollars or e.dollar_mod or e.p_dollars
    if type(money)=='number'and money>0 then for _,v in ipairs(cards(G.jokers,H.active))do local t=source(v);if v~=self and t and t.earned then t.earned(state(t,v.ability.extra,true),money)end end end
   end
   return unpacker(result,2,result.n)
  end
  -- Some mods execute an effect during calculate rather than returning it.
  -- Only intercept the currently evaluated physical Joker's own effects.
  if type(SMODS.calculate_effect)=='function'then
   local effect_ref=SMODS.calculate_effect
   SMODS.calculate_effect=function(effect,card,...)
    local entry=evaluating[#evaluating]
    if entry and entry.card==card and G and H.active(card)then effect=M.boost(effect,entry.context,card,native_ratio(card))end
    return effect_ref(effect,card,...)
   end
  end
  return true
 end
 function M.retry()
  local g=game();local q=g.jfus_dong_deliveries;if not q or #q==0 or not G.STATES or G.OVERLAY_MENU then return end
  if G.STATE~=G.STATES.SHOP and G.STATE~=G.STATES.SELECTING_HAND and G.STATE~=G.STATES.BLIND_SELECT then return end
  D.engine.claim(q[1].keys[1],q)
 end
 return M
end
