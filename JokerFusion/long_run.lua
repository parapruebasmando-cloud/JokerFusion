-- Four native-looking blind panels, two ordinary rounds sharing the native Big
-- state. The UI has a separate Medium id; the game always sees Small/Big/Boss.
return function(cfg,log,settings)
 local M={}
 local function run_state()
  local g=G and G.GAME
  return g and G.STAGES and G.STAGE==G.STAGES.RUN and g.jfus_long_run or nil
 end
 local function active() local s=run_state();return s and s.enabled and s or nil end
 local function resets() return G.GAME.round_resets end
 local function done(v) return v=='Defeated' or v=='Skipped' or v=='Hide' end
 local function medium_mult(v) return math.max(1,v*5/6) end
 function M.money_bonus(base,kind)
  local s=run_state()
  if not s or not s.money_growth or s.difficulty=='hard' or type(base)~='number' or base<=0 then return 0 end
  local excluded=(G.GAME.modifiers or {}).no_blind_reward
  if type(excluded)=='table' and excluded[kind] then return 0 end
  return math.max(0,math.min(10,math.floor(s.wins or 0)))
 end
 local function states(s)
  local b=resets().blind_states
  return s.extra and (s.first_big or 'Defeated') or b.Big,s.extra and b.Big or 'Upcoming'
 end
 local function label(v)
  if type(localize)=='function' then return localize(v or 'Upcoming','blind_states') end
  return v or 'Upcoming'
 end
 local function labels(s)
  local a,b=states(s);s.panel_labels=s.panel_labels or {}
  s.panel_labels.medium=label(a);s.panel_labels.big=label(b)
 end
 function M.prepare()
  local s=active();if not s then return end
  local r=resets();local b=r and r.blind_states;if not b then return end
  if not s.extra and done(b.Big) and b.Big~='Hide' and not done(b.Boss) and b.Boss~='Current' then
   s.first_big=b.Big;s.extra=true;b.Big='Select';b.Boss='Upcoming';G.GAME.blind_on_deck='Big'
  end
  labels(s);return s
 end
 if type(Game.init_game_object)=='function' then
  local old=Game.init_game_object
  Game.init_game_object=function(self,...)
   local game=old(self,...);local mode=settings.difficulty(cfg)
   game.jfus_long_run={enabled=cfg.long_run~=false,difficulty=mode.key,rate=mode.rate,money_growth=cfg.blind_money_growth==true,wins=0,extra=false}
   return game
  end
 end
 if type(reset_blinds)=='function' then
  local old=reset_blinds
  reset_blinds=function(...)
   local s=active();local r=s and resets();local fresh=r and r.blind_states and r.blind_states.Boss=='Defeated'
   local result=old(...)
   if fresh then s.extra=false;s.first_big=nil;s.extra_tag=nil;s.extra_tag_ante=nil;s.extra_orbital=nil;labels(s) end
   return result
  end
 end
 -- Only the native skip action grants the tag, increments skip counters and
 -- dispatches joker/SMODS effects. Redirect its Big->Boss transition once.
 if G and G.FUNCS and type(G.FUNCS.skip_blind)=='function' then
  local old=G.FUNCS.skip_blind
  G.FUNCS.skip_blind=function(...)
   local s=active();local result=old(...)
   if s then M.prepare() end
   return result
  end
 end
 local function walk(node,fn)
  if type(node)~='table' then return end
  fn(node);for _,child in pairs(node.nodes or {}) do walk(child,fn) end
 end
 local function medium_colour()
  return G.C.GREEN or G.C.PURPLE or G.C.ORANGE
 end
 local function big_proto()
  local r=resets();return G.P_BLINDS and r.blind_choices and G.P_BLINDS[r.blind_choices.Big]
 end
 -- Scope changes to the original prototype to the synchronous builder/setter.
 -- Never replace its identity: vanilla new_round/end_round compare it directly.
 local function scoped_medium(proto,fn)
  local mult=proto and proto.mult
  if type(mult)=='number' then proto.mult=medium_mult(mult) end
  local ok,result=pcall(fn)
  if type(mult)=='number' then proto.mult=mult end
  if not ok then error(result,0) end
  return result
 end
 if Blind and type(Blind.set_text)=='function' then
  local old=Blind.set_text
  Blind.set_text=function(self,...)
   local result=old(self,...);local s=active()
   if s and not s.extra and self.name=='Big Blind' then self.loc_name='Ciega mediana' end
   return result
  end
 end
 if Blind and type(Blind.set_blind)=='function' then
  local old=Blind.set_blind
  Blind.set_blind=function(self,blind,reset,...)
   local s=active();local args={...};local unpack_args=table.unpack or unpack;local result
   if s and not s.extra and not reset and blind and blind==big_proto() then
    result=scoped_medium(blind,function()return old(self,blind,reset,unpack_args(args))end)
   else result=old(self,blind,reset,...) end
   if blind and not reset and run_state() then
    local kind=type(self.get_type)=='function' and self:get_type() or G.GAME.blind_on_deck
    local bonus=M.money_bonus(self.dollars,kind)
    if bonus>0 then
     self.dollars=self.dollars+bonus
     if type(self.sound_pings)=='number' then self.sound_pings=self.sound_pings+bonus end
     local current=G.GAME.current_round
     if current then current.dollars_to_be_earned='$'..tostring(self.dollars) end
    end
   end
   return result
  end
 end
 -- All panels use the original builder, animations, tag UI and native controls.
 -- Shrink their horizontal footprint rather than replacing them with buttons.
 local function compact(def)
  walk(def,function(n)
   local c=n.config;if not c then return end
   for _,k in ipairs({'minw','maxw','w','padding'}) do if type(c[k])=='number' and c[k]>0 then c[k]=c[k]*0.76 end end
   if n.n==G.UIT.T and type(c.scale)=='number' then c.scale=c.scale*0.82 end
   if n.n==G.UIT.O and type(c.object)=='table' and c.object.T then
    local o=c.object
    if type(o.scale)=='number' and type(o.update_text)=='function' then
     o.scale=o.scale*0.82;if type(o.maxw)=='number' then o.maxw=o.maxw*0.76 end
     o:update_text()
    end
   end
  end)
  return def
 end
 local function extra_tag(s)
  local r=resets();local ante=r.ante
  if s.extra_tag_ante~=ante then s.extra_tag_ante=ante;s.extra_tag=nil;s.extra_orbital=nil end
  if not s.extra_tag and r.blind_tags and r.blind_tags.Big then
   s.extra_tag=type(get_next_tag_key)=='function' and get_next_tag_key('jfus_extra_'..tostring(ante)) or r.blind_tags.Big
  end
  return s.extra_tag
 end
 local building=false
 local native_choice=create_UIBox_blind_choice
 local function build_choice(kind,run_info,which,...)
  local s=active();local r=run_state() and resets();local args={...};local unpack_args=table.unpack or unpack
  local is_medium=which=='medium' or which=='medium_native'
  local proto=r and r.blind_choices and G.P_BLINDS and G.P_BLINDS[r.blind_choices[kind]]
  local function build()return native_choice(kind,run_info,unpack_args(args))end
  local result
  if s and kind=='Big' and which then
   labels(s)
   local tags=r.blind_tags;local saved_tag=tags and tags.Big
   local b=r.blind_states;local old_big=b.Big;local old_deck=G.GAME.blind_on_deck
   local a,z=states(s);b.Big=is_medium and a or z
   -- The native builder marks the selected slot; scope it to the visual slot.
   if old_deck=='Big' and (is_medium~= (not s.extra)) then G.GAME.blind_on_deck='Small' end
   local old_small=b.Small
   local orig_loc=localize;local orig_colour=get_blind_main_colour
   local orbit=G.GAME.orbital_choices and G.GAME.orbital_choices[r.ante]
   local saved_orbit=orbit and orbit.Big
   if which=='big' then
    if tags then tags.Big=extra_tag(s) end
    if orbit then orbit.Big=s.extra_orbital end
   else
    if type(orig_loc)=='function' then localize=function(a,...)
     if type(a)=='table' and a.type=='name_text' and a.set=='Blind' and a.key==(proto and proto.key or 'bl_big') then return 'Ciega mediana' end
     return orig_loc(a,...)
    end end
    if type(orig_colour)=='function' then get_blind_main_colour=function(k,...)if k=='Big' then return medium_colour() end;return orig_colour(k,...)end end
   end
   local ok,val=pcall(function()if is_medium then return scoped_medium(proto,build) end;return build()end)
   if which=='big' then
    local new_orbit=G.GAME.orbital_choices and G.GAME.orbital_choices[r.ante]
    if new_orbit then s.extra_orbital=new_orbit.Big;new_orbit.Big=saved_orbit end
   end
   if tags then tags.Big=saved_tag end
   b.Big=old_big;b.Small=old_small;G.GAME.blind_on_deck=old_deck;localize=orig_loc;get_blind_main_colour=orig_colour
   if not ok then error(val,0) end;result=val
   if result then walk(result,function(n)
    local c=n.config;if not c then return end
    if which=='medium' then
     if c.id=='Big' then c.id='Medium' end
     if c.id=='tag_Big' then c.id='tag_Medium' end
    end
    if c.ref_value=='Big' and c.ref_table==r.loc_blind_states then c.ref_table=s.panel_labels;c.ref_value=is_medium and 'medium' or 'big' end
   end) end
  else result=build() end
  -- Keep the payout inside the existing native money row.
  if not run_info and result and proto then
   local bonus=M.money_bonus(proto.dollars,kind)
   if bonus>0 then
    local symbol=type(localize)=='function' and localize('$') or '$'
    local original=string.rep(symbol,proto.dollars)..'+'
    walk(result,function(n)local c=n.config;if c and c.text==original then c.text=symbol..tostring(proto.dollars+bonus)..'+' end end)
   end
  end
  if not run_info and result and (building or (s and G.blind_select_opts and G.blind_select_opts.medium)) then compact(result) end
  return result
 end
 if type(native_choice)=='function' then
  create_UIBox_blind_choice=function(kind,run_info,...)
   local s=active();local which
   if s and kind=='Big' and not run_info and resets().blind_states.Big~='Hide' then which=building and 'big' or (s.extra and 'big' or 'medium_native') end
   return build_choice(kind,run_info,which,...)
  end
 end
 -- The native handler handles focus, activation, moving the panel, tag hover,
 -- disabled colours, and skipped stamps. Present it with UI-only aliases.
 if G and G.FUNCS and type(G.FUNCS.blind_choice_handler)=='function' then
  local old=G.FUNCS.blind_choice_handler
  G.FUNCS.blind_choice_handler=function(e,...)
   local s=active();local id=e and e.config and e.config.id
   if not s or not G.blind_select_opts or not G.blind_select_opts.medium or (id~='Medium' and id~='Big') then return old(e,...) end
   local b=resets().blind_states;local a,z=states(s);labels(s)
   local deck=G.GAME.blind_on_deck;local old_big,old_medium=b.Big,b.Medium
   local r=resets();local choices=r.blind_choices;local old_choice=choices and choices.Medium
   if choices then choices.Medium=choices.Big end
   b.Big=z;b.Medium=a
   if deck=='Big' and not s.extra then G.GAME.blind_on_deck='Medium' end
   local orig=get_blind_main_colour
   if type(orig)=='function' then get_blind_main_colour=function(k,...)if k=='Medium' then return medium_colour() end;return orig(k,...) end end
   local ok,val=pcall(old,e,...)
   get_blind_main_colour=orig;G.GAME.blind_on_deck=deck;b.Big=old_big;b.Medium=old_medium
   if choices then choices.Medium=old_choice end
   if not ok then error(val,0) end;return val
  end
 end
 local function find_object_row(node,obj)
  if not node or not node.nodes then return end
  for i,v in pairs(node.nodes)do if type(i)=='number' and type(v)=='table' and v.config and v.config.object==obj then return node,i end end
  for _,v in pairs(node.nodes)do local row,i=find_object_row(v,obj);if row then return row,i end end
 end
 if type(create_UIBox_blind_select)=='function' then
  local old=create_UIBox_blind_select
  create_UIBox_blind_select=function(...)
   local s=M.prepare();if not s or resets().blind_states.Big=='Hide' or type(native_choice)~='function' or not UIBox or type(UIBox_dyn_container)~='function' then return old(...) end
   building=true;local ok,result=pcall(old,...);building=false;if not ok then error(result,0) end
   local opts=G.blind_select_opts;local row,i
   if opts and opts.big then row,i=find_object_row(result,opts.big) end
   if not row then
    -- Unknown layout: leave native controls operable, never add a fake strip.
    if log then log('JokerFusion: native blind layout not recognised; four-panel UI unavailable') end
    return result
   end
   building=true;local ok2,definition=pcall(build_choice,'Big',nil,'medium');building=false;if not ok2 then error(definition,0) end
   opts.medium=UIBox{definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.CLEAR},nodes={UIBox_dyn_container({definition},false,medium_colour())}},config={align='bmi',offset={x=0,y=0}}}
   row.config=row.config or {};row.config.padding=0.13
   local keys={};for k,v in pairs(row.nodes) do if type(k)=='number' and v then keys[#keys+1]=k end end;table.sort(keys)
   local packed={};for _,k in ipairs(keys)do if k==i then packed[#packed+1]={n=G.UIT.O,config={align='cm',object=opts.medium}} end;packed[#packed+1]=row.nodes[k] end;row.nodes=packed
   labels(s);return result
  end
 end
 return M
end
