-- Scoring-only Blueprint evaluation. Recompile bundled recipes with an isolated
-- environment: no mutating Card/Game methods or reward/upgrade helpers are called.
return function(load,H,clone,log)
 local B={defs={},errors={}}
 local env={math=math,table=table,string=string,pairs=pairs,ipairs=ipairs,next=next,type=type,tonumber=tonumber,tostring=tostring,select=select,assert=assert,unpack=unpack or table.unpack}
 local safe,world,cash={},nil,0
 local function no()return false end
 local function empty()return {} end
 setmetatable(safe,{__index=function()return no end})
 for _,k in ipairs({'times','rarities'})do safe[k]=H[k] end
 function safe.rank(v)return v and v.get_id and v:get_id() end
 function safe.face(v)return v and v.is_face and v:is_face(true) end
 function safe.faces(t)local n=0;for _,v in ipairs(t or {})do if safe.face(v)then n=n+1 end end;return n end
 function safe.royal(v)local n=safe.rank(v);return n==12 or n==13 end
 function safe.queen(v)return safe.rank(v)==12 end
 function safe.center(v)return v and v.config and v.config.center end
 function safe.enhanced(v)local x=safe.center(v);return x and x.set=='Enhanced'end
 function safe.stone(v)local x=safe.center(v);return x and x.key=='m_stone'end
 function safe.live(v)return v and not v.removed and not v.getting_sliced and not v.jfus_preview and not v.jfus_virtual end
 function safe.active(v)return safe.live(v)and not v.debuff and v.area==world.jokers and v.added_to_deck~=false end
 function safe.cards(area,filter)local t={};for _,v in ipairs(area and (area.cards or area)or {})do if safe.live(v)and(not filter or filter(v))then t[#t+1]=v end end;return t end
 function safe.played(c)return c.individual and c.cardarea==world.play and not c.repetition and c.other_card and not c.other_card.debuff end
 function safe.held(c)return c.individual and c.cardarea==world.hand and c.other_card and not c.other_card.debuff and not c.repetition end
 function safe.clean_event(c)return not c.retrigger_joker and not c.repetition end
 function safe.boss()local b=world.GAME.blind;return b and b.boss and b or nil end
 function safe.boss_key()local b=safe.boss();return b and b.config and b.config.blind and b.config.blind.key end
 function safe.empty_slots()return math.max(0,(world.jokers.config.card_limit or 0)-#world.jokers.cards)end
 function safe.is_negative(v)return v and v.edition and(v.edition.negative or v.edition.key=='e_negative')end
 function safe.is_playing(v)for _,p in ipairs(world.playing_cards)do if p==v then return true end end;return false end
 function safe.round_epoch()return world.GAME.jfus_round_epoch or 0 end
 function safe.was_drawn(v)local t=world.GAME.jfus_drawn_cards;return v and ((v.ability and v.ability.jfus_draw_epoch==safe.round_epoch())or(v.playing_card~=nil and t and t[tostring(v.playing_card)]==safe.round_epoch()))end
 function safe.stayed_held(v)return v and v.ability and v.ability.jfus_first_held==safe.round_epoch()and v.ability.jfus_left_epoch~=safe.round_epoch()end
 function safe.consumable_key(v)local x=safe.center(v);return x and x.consumeable and x.key end
 function safe.is_planet(v)local x=safe.center(v);return x and x.set=='Planet'end
 function safe.exponent(x)if env.mult and x>1 then return {mult=env.mult^x-env.mult}end end
 function safe.adjacent(v)local t={};for i,c in ipairs(world.jokers.cards)do if c==v then t[1]=world.jokers.cards[i-1];if not t[1]then t[1]=world.jokers.cards[i+1]else t[2]=world.jokers.cards[i+1]end;break end end;return t end
 safe.pool=empty;safe.pick=empty;safe.tag_keys=empty;safe.edition_keys=empty;safe.reveal_deck=empty
 safe.random=function()return .5 end
 -- Only immediate scoring income, never permanent rewards. Non-scoring events
 -- are excluded before executing a copied recipe.
 function safe.money(n)if type(n)=='number' and n>0 then cash=cash+n end end
 env.ease_dollars=safe.money
 env.number_format=tostring
 local approved=load('divine/blueprint_compat.lua')()
 local bundled={}
 for _,p in ipairs(load('divine/manifest.lua')())do bundled[p]=true end
 local function setenv(chunk)
  if setfenv then setfenv(chunk,env);return true end
  if debug and debug.getupvalue and debug.setupvalue then for i=1,20 do local k=debug.getupvalue(chunk,i);if not k then break end;if k=='_ENV'then debug.setupvalue(chunk,i,env);return true end end end
  return false
 end
 -- Only the declared bundled recipes are enabled. Custom packs must opt in
 -- by defining a separate explicit blueprint calculator (future API).
 function B.load(path)
  if not bundled[path] then return end
  local ok,defs=pcall(function()local f=load(path);assert(setenv(f),'isolated Lua environment unavailable');return f()(safe)end)
  if not ok then log('Blueprint: '..path..': '..tostring(defs));return end
  for _,d in ipairs(defs)do if approved[d.id]then B.defs[d.id]=d.calculate end end
 end
 local function snapshot(card,c)
  local map={};local W={GAME={},P_CENTER_POOLS={},P_TAGS={},P_CENTERS={}};world=W
  local function data(v,seen)
   if type(v)~='table'then if type(v)=='function'or type(v)=='userdata'or type(v)=='thread'then return nil end;return v end
   -- Big-number objects are value types. Keep their arithmetic metatable,
   -- but clone their fields so the original is never written by the recipe.
   local mt=getmetatable(v);if mt and (mt.__add or mt.__mul or mt.__pow)then return clone(v)end
   seen=seen or {};if seen[v]then return seen[v]end;local t={};seen[v]=t
   for k,x in pairs(v)do if type(k)=='string'or type(k)=='number'or type(k)=='boolean'then t[k]=data(x,seen)end end;return t
  end
  local function center(v)
   if not v then return end;if map[v]then return map[v]end
   local t={};map[v]=t;for _,k in ipairs({'key','set','name','rarity','consumeable','jfus_divine','blueprint_compat','hidden','unlocked','discovered','no_pool_flag','no_doe','demo'})do t[k]=v[k]end;t.config=data(v.config);return t
  end
  local function view(v)
   if not v then return end;if map[v]then return map[v]end
   local t={};map[v]=t
   for _,k in ipairs({'ID','unique_val','playing_card','sell_cost','debuff','removed','getting_sliced','added_to_deck','jfus_preview','jfus_virtual','jfus_repr_scored'})do t[k]=v[k]end
   t.base=data(v.base);t.edition=data(v.edition);t.ability={};for _,k in ipairs({'extra_value','perma_bonus','jfus_draw_epoch','jfus_first_held','jfus_left_epoch','jfus_all_suits','jfus_antonio_zerco','jfus_bian_void','consumeable'})do if v.ability then t.ability[k]=data(v.ability[k])end end;t.config={center=center(v.config and v.config.center)}
   t.area=map[v.area];t.get_id=function()if v.get_id then return v:get_id()end end;t.is_face=function(_,...)if v.is_face then return v:is_face(...)end end
   t.set_ability=no;t.set_edition=no;t.set_cost=no;return t
  end
  for _,k in ipairs({'jokers','hand','play','deck','discard','consumeables'})do local a=G[k];if a then W[k]={config={card_limit=a.config and a.config.card_limit or 0}};map[a]=W[k]end end
  local function list(src)local t={};for i,v in ipairs(src or {})do t[i]=view(v)end;return t end
  -- Materialize areas only if the copied formula actually reads them. The
  -- common XMulti formula does not need to clone an entire incremental deck.
  for _,k in ipairs({'jokers','hand','play','deck','discard','consumeables'})do local a=G[k];if a then setmetatable(W[k],{__index=function(t,key)if key=='cards'or key=='highlighted'then local x=list(a[key]);rawset(t,key,x);return x end end})end end
  setmetatable(W,{__index=function(t,key)if key=='playing_cards'then local x=list(G.playing_cards);rawset(t,key,x);return x end end})
  W.STATE=G.STATE;W.STATES=data(G.STATES)
  for _,k in ipairs({'dollars','bankrupt_at','hands','current_round','round_resets','used_vouchers','jfus_round_epoch','jfus_initial_hand_size','jfus_bian_claims'})do W.GAME[k]=data(G.GAME[k])end
  setmetatable(W.GAME,{__index=function(t,k)if k=='jfus_drawn_cards'then local v=data(G.GAME.jfus_drawn_cards or {});rawset(t,k,v);return v end end})
  W.GAME.hands=W.GAME.hands or {};W.GAME.current_round=W.GAME.current_round or {};W.GAME.used_vouchers=W.GAME.used_vouchers or {}
  local blind=G.GAME.blind;if blind then W.GAME.blind={boss=blind.boss,disabled=blind.disabled,chips=data(blind.chips),config={blind={key=blind.config and blind.config.blind and blind.config.blind.key}}}end
  setmetatable(W.P_CENTERS,{__index=function(t,k)local v=center(G.P_CENTERS and G.P_CENTERS[k]);rawset(t,k,v);return v end})
  local ctx={joker_main=c.joker_main,individual=c.individual,repetition=c.repetition,final_scoring_step=c.final_scoring_step,scoring_name=c.scoring_name,cardarea=map[c.cardarea],other_card=view(c.other_card),other_joker=view(c.other_joker),full_hand=list(c.full_hand),scoring_hand=list(c.scoring_hand),retrigger_joker=c.retrigger_joker}
  local host=view(card);host.jfus_act_target=view(card.jfus_act_target);host.jfus_repr_target=view(card.jfus_repr_target)
  return W,ctx,host,data(card.ability.extra)
 end
 local keys={chips=true,mult=true,xchips=true,xmult=true,repetitions=true,dollars=true,x_chips=true,x_mult=true}
 function B.calculate(id,card,c)
  if not B.defs[id] or c.no_blueprint or c.end_of_round or c.before or c.after or c.setting_blind or c.destroy_card or c.remove_playing_cards or c.discard or c.using_consumeable or c.selling_card or c.buying_card then return end
  if not(c.joker_main or c.individual or c.repetition or c.other_joker or c.final_scoring_step)then return end
  local ok,result=pcall(function()
   local w,ctx,host,s=snapshot(card,c);env.G=w;env.mult=mult;env.hand_chips=hand_chips;cash=0
   local ret=B.defs[id](s,ctx,host);local out={};if type(ret)=='table'then for k,v in pairs(ret)do if keys[k]and((type(v)=='number' and v==v and v~=math.huge and v~=-math.huge)or type(v)=='table')then out[k]=v end end end
   if cash>0 then out.dollars=(out.dollars or 0)+cash end
   if next(out)then return out end
  end)
  env.G=nil;env.mult=nil;env.hand_chips=nil;world=nil;cash=0
  if not ok then if not B.errors[id]then B.errors[id]=tostring(result);log('Blueprint '..id..': '..tostring(result))end;return end
  return result
 end
 return B
end
