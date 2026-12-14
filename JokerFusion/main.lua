local mod = SMODS.current_mod
SMODS.Atlas{key='modicon',path='modicon.png',px=32,py=32}
local cfg = mod.config
local Settings=assert(SMODS.load_file("settings.lua"))()
Settings.normalize(cfg)
local startup=Settings.snapshot(cfg)
local engine = assert(SMODS.load_file('recipes.lua'))()
cfg.seed = engine.seed(cfg.seed) or '1797282257709773'
cfg.restrict_rarity = true -- Ascension gates are mandatory in v0.6.
cfg.options=math.floor(math.max(1,math.min(5,tonumber(cfg.options) or 1)))
if cfg.include_modded == nil then cfg.include_modded = true end
if cfg.ability_mode == nil then cfg.ability_mode = false end
local A=assert(SMODS.load_file('abilities.lua'))()
local R,D,L,Art
if cfg.divine_mode == nil then cfg.divine_mode = true end
if cfg.split_art == nil then cfg.split_art = true end
if cfg.torn_art == nil then cfg.torn_art = true end
if cfg.floating_art == nil then cfg.floating_art = true end
if cfg.mixed_art == nil then cfg.mixed_art = false end
local function two_only() return true end
local selection_clock=0
local selection_order=setmetatable({},{__mode="k"})
local function mark_order(c) selection_clock=selection_clock+1; selection_order[c]=selection_clock end
local ui = {draft=cfg.seed, message='Semilla activa: '..cfg.seed}
local busy, pending, preview = false, nil, nil
local browser
local reserve_ui={page=1,selected={},dirty=true,label="Reserva"}
local reserve_limit=20
local Guard=assert(SMODS.load_file("reserve_guard.lua"))()
local function reserve()
    G.GAME.jfus_reserve=G.GAME.jfus_reserve or {}
    return G.GAME.jfus_reserve
end
local function clone(v,seen)
    if type(v)~='table' then return v end
    seen=seen or {}; if seen[v] then return seen[v] end
    local t={}; seen[v]=t; for k,x in pairs(v) do t[k]=clone(x,seen) end
    local mt=getmetatable(v); if type(mt)=='table' then setmetatable(t,mt) end; return t
end
local function save()
    if type(SMODS.save_mod_config)=='function' then SMODS.save_mod_config(mod) end
end
local menu_colour={0x33/255,0x44/255,0x46/255,1}
local function text(s, scale, colour)
    return {n=G.UIT.T,config={text=s,scale=scale or 0.35,colour=colour or G.C.UI.TEXT_LIGHT,shadow=true}}
end
local function row(nodes)
    return {n=G.UIT.R,config={align='cm',padding=0.06},nodes=nodes}
end
local function button(label, action, colour, width)
    return {n=G.UIT.C,config={align='cm',padding=0.12,minw=width or 2,r=0.1,hover=true,shadow=true,colour=colour or G.C.GREEN,button=action},nodes={text(label,0.35)}}
end
local function tray(rows)
    return {n=G.UIT.R,config={align='cm',colour={.095,.145,.15,1},r=.16,padding=.085,
        outline=.035,outline_colour={.33,.44,.45,1}},nodes={
        {n=G.UIT.C,config={align='cm',padding=0},nodes=rows}}}
end
G.FUNCS.jfus_apply_seed=function()
    local s=engine.seed(ui.draft)
    if not s then ui.message='Escribe solo numeros'; return end
    cfg.seed=s; ui.draft=s; ui.message='Semilla activa: '..s; save()
end
G.FUNCS.jfus_random_seed=function()
    local s=tostring(os.time())..string.format('%06d',math.random(0,999999))
    cfg.seed=s; ui.draft=s; ui.message='Semilla activa: '..s; save()
end
G.FUNCS.jfus_option_count=function(args) cfg.options=math.max(1,math.min(5,math.floor(tonumber(args.to_val) or tonumber(args.to_key) or 3))); save() end
local update_shader_config=assert(SMODS.load_file('config_ui.lua'))()(mod,cfg,Settings,ui,save,function(apply) if Art then if apply then Art.configure(Settings.snapshot(cfg)) else Art.refresh() end end end,text,row,button,function(draft) if Art then return Art.shader_preview(draft) end end)
local function center(card)
    return card and card.config and card.config.center
end
local function owned(card)
    if not (card and G.jokers and card.area==G.jokers and not card.removed and not card.getting_sliced and (not card.dissolve or card.dissolve==0)) then return false end
    for _,c in ipairs(G.jokers.cards or {}) do if c==card then return center(card) and center(card).set=='Joker' end end
    return false
end
local function safe_state()
    if not (G.STAGE==G.STAGES.RUN and G.GAME and G.jokers and G.STATES) then return false end
    local s=G.STATE
    return s==G.STATES.SHOP or s==G.STATES.BLIND_SELECT or s==G.STATES.SELECTING_HAND
end
local function notify(card,msg,colour)
    if card and type(card_eval_status_text)=='function' then
        card_eval_status_text(card,'extra',nil,nil,nil,{message=msg,colour=colour or G.C.GREEN})
    end
end
local graph, graph_game, graph_error, graph_settings
local scans={}
local function descriptor(c,key)
    -- Only standard 1..4 or named equivalents have a defined tier. Unknown mod rarity = tier 3.
    local r=c.rarity
    local rarity=SMODS.Rarities and SMODS.Rarities[r]
    local tier=rarity and rarity.jfus_tier
    return {key=key or c.key,rarity=r,tier=tier,modded=not not (c.mod or c.original_mod or c.mod_id),shop=c.unlocked~=false and not c.no_pool_flag and not c.no_doe and not c.demo}
end
local function catalog()
    local result,seen={},{}
    local function add(c,k)
        if type(c)~='table' or c.set~='Joker' or c.no_collection then return end
        k=c.key or k
        if D.by_key[k] then return end
        if type(k)~='string' or seen[k] then return end
        -- Respect explicitly banned challenge keys. Locked centers cannot be manufactured.
        if c.unlocked==false or (G.GAME and G.GAME.banned_keys and G.GAME.banned_keys[k]) then return end
        seen[k]=true; result[#result+1]=descriptor(c,k)
    end
    for _,c in ipairs((G.P_CENTER_POOLS or {}).Joker or {}) do add(c) end
    for k,c in pairs(G.P_CENTERS or {}) do add(c,k) end
    return result
end
local function clear_busy() busy=false; pending=nil end
local function log_error(err)
    if type(sendErrorMessage)=='function' then sendErrorMessage(tostring(err),'JokerFusion') else print('[JokerFusion] '..tostring(err)) end
end
R=assert(SMODS.load_file('runtime.lua'))()(A,clone,log_error)
D=assert(SMODS.load_file('divine/registry.lua'))()(function(path) return assert(SMODS.load_file(path)) end,clone,log_error,mod)
D.register()
Art=assert(SMODS.load_file('divine/art.lua'))()(D,log_error,cfg,function() return assert(SMODS.load_file('divine/art_split.lua'))() end,startup)
assert(SMODS.load_file('long_run.lua'))()(cfg,log_error,Settings)
L=assert(SMODS.load_file('legendary.lua'))()(mod,cfg,log_error,startup)
assert(SMODS.load_file('deck.lua'))()(D,cfg,log_error,startup)
local Decks
local Lineage=assert(SMODS.load_file('lineage_deck.lua'))()(D,cfg,mod,log_error)
D.engine.install(D,log_error)
D.rework.install()
D.advanced.install(D)
D.polish.install()
assert(SMODS.load_file('fusion_tarot.lua'))()(D)
local divine_calc=mod.calculate
mod.calculate=function(self,context,...)
    local result=divine_calc and divine_calc(self,context,...)
    if context.first_hand_drawn or context.before then
        for _,p in ipairs(G.playing_cards or {}) do
            local a=p.ability
            if a and type(a.perma_repetitions)=='number' and type(a.jfus_perma_reps)=='number' then
                a.perma_repetitions=a.perma_repetitions+a.jfus_perma_reps;a.jfus_perma_reps=nil
            end
        end
    end
    D.rework.context(context)
    -- Planet charges persist even if the divine is sold before use.
    if G.GAME then D.helpers.origin_context(context) end
    D.helpers.consume_planet_charges(context)
    local advanced=D.advanced.context(D,context)
    if advanced then if result then for k,v in pairs(advanced) do result[k]=v end else result=advanced end end
    if context.repetition and context.other_card and context.other_card.ability and (context.cardarea==G.play or context.cardarea==G.hand) and not context.other_card.debuff then
        local n=(context.other_card.ability.jfus_perma_reps or 0)+(context.cardarea==G.hand and (context.other_card.ability.jfus_perma_held_reps or 0) or 0)
        if n>0 then if result then result.repetitions=(result.repetitions or 0)+n else result={repetitions=n} end end
    end
    return result
end
local function get_graph()
    if not G.GAME or G.STAGE~=G.STAGES.RUN then return nil end
    local settings_key=table.concat({cfg.seed,tostring(cfg.include_modded),tostring(cfg.restrict_rarity),tostring(cfg.options),tostring(cfg.reworks_only),tostring(cfg.divine_mode)},'|')
    if graph_game==G.GAME and graph_settings==settings_key then return graph end
    graph_game=G.GAME; graph_settings=settings_key; graph=nil; graph_error=nil; scans={}
    -- No progression data or shop overrides. Rebuild on new run or config change.
    local ok,g,err=pcall(engine.build,cfg.seed,catalog(),cfg)
    if ok then graph=g; graph_error=err else graph_error=g end
    if not graph then log_error(graph_error or 'Catalogo invalido') end
    return graph
end
local function item_key(c) return c.jfus_stored and c.key or (center(c) and center(c).key) end
local function valid_item(c)
    if c.jfus_stored then
        for _,v in ipairs(reserve()) do if v==c then return G.P_CENTERS[c.key]~=nil end end
        return false
    end
    return owned(c)
end
-- A combined card is final, regardless of the selected fusion mode or reserve.
local function fusion_block(items)
    for _,c in ipairs(items) do
        if R.is_fused(c) then return 'Fusion no disponible: comodin ya fusionado' end
    end
    -- Preserve the explicit Divine replacement mechanic of the Evolution deck.
    local evolution=Decks and Decks.kind and Decks.kind()=='evolution'
    if not evolution then
        for _,c in ipairs(items) do
            local k=item_key(c);local v=k and G.P_CENTERS[k]
            if D.by_key[k] or (v and (v.jfus_divine or v.rarity=='jfus_divine')) then
                return 'Fusion no disponible: comodin Divino'
            end
        end
    end
end
local function resolve(items)
    if fusion_block(items) then return {} end
    if Decks and Decks.restricted() then
        for _,c in ipairs(items)do if #R.parts(c)>0 then return {} end end
        local result=Decks.resolve(items);if result~=nil then return result end
    end
    if Lineage.active() then
        local keys={}
        for i,c in ipairs(items) do if D.by_key[item_key(c)] or #R.parts(c)>0 then return {} end;keys[i]=item_key(c) end
        return Lineage.resolve(keys)
    end
    for _,c in ipairs(items) do if D.by_key[item_key(c)] or R.is_fused(c) then return {} end end
    local keys,rarities={},{}
    for i,c in ipairs(items) do
        local k=item_key(c); if not k then return {} end
        keys[i]=k; rarities[i]=G.P_CENTERS[k] and G.P_CENTERS[k].rarity
    end
    if cfg.divine_mode or (Decks and Decks.restricted()) then return engine.resolve_divine(get_graph(),keys,rarities,function(a,b) return D.lookup(a,b,cfg.include_modded) end) end
    return engine.resolve(get_graph(),keys,rarities)
end
local function contains(list,key) for _,k in ipairs(list or {}) do if k==key then return true end end return false end
local function remove_stored(c)
    for i,v in ipairs(reserve()) do if v==c then table.remove(reserve(),i); break end end
    reserve_ui.selected[c]=nil; reserve_ui.dirty=true
end
local function consume(c)
    if c.jfus_stored then remove_stored(c); return end
    c:remove_from_deck(); if c.area then if c.highlighted and c.area.remove_from_highlighted then c.area:remove_from_highlighted(c) end; c.area:remove_card(c) end; c:remove()
end
local function snapshot(c)
    local data=clone(c:save()); data.added_to_deck=false; data.highlighted=false
    return {jfus_stored=true,key=center(c).key,data=data,sell_cost=c.sell_cost}
end
D.engine.can_reserve_reward=function()return #reserve()<reserve_limit end
D.engine.reserve_reward=function(new)
    if #reserve()>=reserve_limit or not center(new) then return false end
    local entry=snapshot(new);new:remove();reserve()[#reserve()+1]=entry;reserve_ui.dirty=true
    pcall(L.record_key,entry.key);return true
end
local function save_run_now() if type(save_run)=='function' then pcall(save_run) end end
local function deck_remove(c)
    if not valid_item(c) then return false end
    local ok,err=pcall(consume,c);if not ok then log_error(err);return false end
    reserve_ui.dirty=true
    return not valid_item(c)
end
local function deck_store(c)
    if not owned(c) then return false end
    local e=snapshot(c)
    if not deck_remove(c) then return false end
    if #reserve()<reserve_limit then reserve()[#reserve()+1]=e
    else local s=G.GAME.jfus_challenge_deck;s.overflow=s.overflow or {};s.overflow[#s.overflow+1]=e end
    reserve_ui.dirty=true;return true
end
local function deck_flush(s)
    while s.overflow and s.overflow[1] and #reserve()<reserve_limit do
        reserve()[#reserve()+1]=table.remove(s.overflow,1);reserve_ui.dirty=true
    end
end
local function deck_transform(c,k)
    if not valid_item(c) or not D.mode_allows(k) then return false end
    if c.jfus_stored then
        local new
        local ok,result=pcall(function()
            new=SMODS.create_card{set='Joker',area=G.jokers,key=k,no_edition=true,skip_materialize=true,allow_duplicates=true}
            assert(new and center(new).key==k)
            if c.data.edition then new:set_edition(clone(c.data.edition),true,true) end
            Art.apply(new,D.by_key[k].a)
            return snapshot(new)
        end)
        if new then pcall(new.remove,new) end
        if not ok then log_error(result);return false end
        c.key,c.data,c.sell_cost=result.key,result.data,result.sell_cost
        reserve_ui.dirty=true;return true
    end
    local new;local ok,err=pcall(function()
        new=SMODS.create_card{set='Joker',area=G.jokers,key=k,no_edition=true,skip_materialize=true,allow_duplicates=true}
        assert(new and center(new) and center(new).key==k,'Transformación incorrecta')
        if c.edition and new.set_edition then new:set_edition(clone(c.edition),true,true) end
        Art.apply(new,D.by_key[k].a)
        new:add_to_deck();G.jokers:emplace(new);assert(owned(new))
    end)
    if not ok then if new then pcall(function() if new.added_to_deck then new:remove_from_deck() end;if new.area then new.area:remove_card(new)end;new:remove()end)end;log_error(err);return false end
    if not deck_remove(c) then deck_remove(new);return false end
    if new.start_materialize then pcall(new.start_materialize,new)end
    pcall(notify,new,'Transformado',G.C.GREEN);return true
end
Decks=assert(SMODS.load_file('challenge_decks.lua'))()(D,cfg,mod,log_error,L,{engine=engine,graph=get_graph,remove=deck_remove,store=deck_store,flush=deck_flush,transform=deck_transform})
local function fuse(items,expected)
    if not safe_state() then return end
    local seen,active,stored,negative={},0,0,0
    for _,c in ipairs(items) do
        if seen[c] or not valid_item(c) then return end; seen[c]=true
        if c.jfus_stored then stored=stored+1 else active=active+1; if c.edition and c.edition.negative then negative=negative+1 end end
    end
    if not contains(resolve(items),expected) then return end
    local ingredients={};for _,c in ipairs(items)do ingredients[#ingredients+1]=item_key(c)end
    local replace,why=Decks.replacement(items,expected)
    if replace==false then pcall(notify,items[1],why,G.C.RED);return end
    local consumed={};for _,c in ipairs(items)do consumed[#consumed+1]=c end
    if replace and not seen[replace] then consumed[#consumed+1]=replace;active=active+1;if replace.edition and replace.edition.negative then negative=negative+1 end end
    local ok,new=pcall(SMODS.create_card,{set='Joker',area=G.jokers,key=expected,no_edition=true,skip_materialize=true,allow_duplicates=true,key_append='jfus'})
    if not ok or not new or not center(new) or center(new).key~=expected then
        if ok and new and new.remove then pcall(function() new:remove() end) end
        log_error(ok and 'Resultado incorrecto' or new); return
    end
    if D.by_key[expected] then Art.apply(new,(Decks.kind()=='wild' or D.by_key[item_key(items[1])]) and D.by_key[expected].a or item_key(items[1])) end
    Decks.prepare(new,true)
    local to_reserve=not replace and (active==0 or (#G.jokers.cards-active>=G.jokers.config.card_limit-negative))
    if to_reserve and #reserve()-stored>=reserve_limit then new:remove(); return end
    local result
    local added,err=pcall(function()
        if to_reserve then result=snapshot(new); new:remove()
        else new:add_to_deck(); G.jokers:emplace(new); assert(owned(new)) end
    end)
    if not added then
        pcall(function() if new.added_to_deck then new:remove_from_deck() end; if new.area then new.area:remove_card(new) end; new:remove() end)
        log_error(err); return
    end
    for _,c in ipairs(consumed) do consume(c) end
    if result then reserve()[#reserve()+1]=result; L.record_key(result.key) else
        if new.start_materialize then new:start_materialize() end; notify(new,'Fusion!',G.C.GREEN)
    end
    Decks.fused(expected,ingredients);reserve_ui.dirty=true; if play_sound then play_sound('tarot1') end; save_run_now()
end
-- Ability mode retains one physical card; only the other card is consumed.
local function ability_plan(items)
    if #items~=2 then return nil end
    local a,b=items[1],items[2]
    -- Prefer an active carrier so reserve fusions do not deactivate abilities.
    if a.jfus_stored and not b.jfus_stored then a,b=b,a end
    local ca,cb=A.count(R.parts(a)),A.count(R.parts(b))
    local plan={a=a,b=b,key=R.key(a),price=A.price(ca,cb),count=2}
    local ok,why=R.supports(R.key(a),false)
    local blocked=fusion_block(items)
    if blocked then ok=false; why=blocked end
    if D.by_key[R.key(a)] or D.by_key[R.key(b)] then ok=false; why="Fusion no disponible: comodin Divino" end
    if ok and (ca>1 or cb>1 or #R.parts(a)>0 or #R.parts(b)>0) then ok=false; why="Solo se pueden fusionar 2 comodines base" end
    if ok then ok,why=R.supports(R.key(b),true) end
    if ok then
        for _,item in ipairs({a,b}) do
            for _,part in ipairs(R.parts(item)) do
                ok,why=R.supports(part.key,true)
                if not ok then break end
            end
            if not ok then break end
        end
    end
    if not ok then plan.error=why end
    return plan
end
local function can_pay(price)
    if price==0 then return true end
    local ok,result=pcall(function()
        local dollars=G.GAME.dollars or 0
        if type(to_big)=='function' then return to_big(dollars)>=to_big(price) end
        return dollars>=price
    end)
    return ok and result
end
local function fuse_abilities(items,expected,price)
    if Lineage.active() or Decks.restricted() or not cfg.ability_mode or not safe_state() or not valid_item(items[1]) or not valid_item(items[2]) or items[1]==items[2] then return end
    local plan=ability_plan(items)
    if not plan or plan.error or plan.key~=expected or plan.price~=price or not can_pay(price) then return end
    local a,b=plan.a,plan.b
    local parts={{key=R.key(b),ability=clone(R.ability(b))}}
    if price>0 and type(ease_dollars)~='function' then return end
    consume(b)
    if a.jfus_stored then
        a.data.jfus_parts=parts
        a.data.jfus_pair_art={a=R.key(a),b=R.key(plan.b)}
    else
        a.jfus_parts=parts
        a.jfus_pair_art={a=R.key(a),b=R.key(plan.b)}
        if Art and Art.apply_pair then Art.apply_pair(a,R.key(a),R.key(plan.b)) end
    end
    if price>0 then ease_dollars(-price,true) end
    reserve_ui.selected={}; reserve_ui.dirty=true
    if not a.jfus_stored then
        if a.area and a.highlighted then a.area:remove_from_highlighted(a) end
        notify(a,plan.count..' habilidades',G.C.GREEN)
        if a.juice_up then a:juice_up() end
    end
    if play_sound then play_sound('tarot1') end
    save_run_now()
end
-- The preview lives in a local visual area, never in G.jokers or the shop.
local function registered(list, object)
    for _,v in pairs(list or {}) do if v==object then return true end end
    return false
end
local function dispose(p)
    if not p then return end
    -- UIBox owns the CardArea object and removes it (including its card).
    -- A run teardown may already have removed these objects.
    if p.box and registered(G.I and G.I.UIBOX,p.box) then
        p.box:remove()
    elseif p.area and registered(G.I and G.I.CARDAREA,p.area) then
        p.area:remove()
        if p.area2 and registered(G.I and G.I.CARDAREA,p.area2) then p.area2:remove() end
    elseif p.card and registered(G.I and G.I.CARD,p.card) then
        p.card:remove()
    end
end
local function clear_preview()
    local p=preview; preview=nil
    if p then
        local ok,err=pcall(dispose,p)
        if not ok then log_error(err) end
    end
end
local function allowed()
    return safe_state() and (not G.OVERLAY_MENU or (browser and browser.open and G.OVERLAY_MENU==browser.box)) and not G.OVERLAY_TUTORIAL and not G.VIEWING_DECK and not G.TAROT_INTERRUPT
end
local function selection(ignore_busy)
    if not allowed() or (busy and not ignore_busy) or (browser and browser.open) then return end
    local items={}
    for _,c in ipairs(G.jokers.highlighted or {}) do if owned(c) then items[#items+1]=c end end
    for _,c in ipairs(reserve()) do if reserve_ui.selected[c] and valid_item(c) then items[#items+1]=c end end
    if cfg.divine_mode or Lineage.active() or Decks.restricted() then
        for _,c in ipairs(items) do if not selection_order[c] then mark_order(c) end end
        table.sort(items,function(a,b) return selection_order[a]<selection_order[b] end)
        if #items==2 then return items end
    elseif cfg.ability_mode then if #items==2 then return items end
    elseif #items==2 then return items end
end
local function signature(items)
    local keys={}; for i,c in ipairs(items) do keys[i]=item_key(c) end
    local blocked=fusion_block(items)
    if blocked then return engine.signature(keys).."|blocked|"..blocked end
    if (cfg.divine_mode and cfg.ability_mode and not Lineage.active() and not Decks.restricted()) then
        local p=ability_plan(items)
        return table.concat(keys,"|").."|both|"..tostring(get_graph())..'|'..tostring(p and p.price)..'|'..tostring(p and can_pay(p.price))..'|'..tostring(p and p.error)
    end
    if cfg.divine_mode or Lineage.active() or Decks.restricted() then return table.concat(keys,"|").."|divine|"..tostring(get_graph())..'|'..tostring((G.GAME.jfus_challenge_deck or {}).anchor) end
    if cfg.ability_mode then
        local p=ability_plan(items)
        return engine.signature(keys)..'|abilities|'..tostring(p and p.price)..'|'..tostring(p and can_pay(p.price))..'|'..tostring(p and p.error)
    end
    return engine.signature(keys)..'|'..tostring(get_graph())
end
local function matches(p,items)
    if not p or not items or p.game~=G.GAME or p.owner~=G.jokers or #items~=#p.items or p.sig~=signature(items) then return false end
    for _,c in ipairs(items) do if not contains(p.items,c) then return false end end
    return true
end
local function confirm_divine(p,key)
    if p~=preview or fusion_block(p.items) or not matches(p,selection()) or not contains(p.keys,key) then return end
    busy=true; pending=p.game
    G.E_MANAGER:add_event(Event({trigger='immediate',func=function()
        if pending==p.game and p.game==G.GAME then
            local ok,err=xpcall(function()
                if matches(p,selection(true)) then clear_preview(); fuse(p.items,key) end
            end,debug.traceback)
            if not ok then log_error(err) end
            clear_busy()
        elseif pending==p.game then clear_busy() end
        return true
    end}))
end
local function confirm_ability(p)
    if p~=preview or fusion_block(p.items) or not matches(p,selection()) or not p.plan or p.plan.error or not can_pay(p.plan.price) then return end
    busy=true; pending=p.game
    G.E_MANAGER:add_event(Event({trigger='immediate',func=function()
        if pending==p.game and p.game==G.GAME then
            local ok,err=xpcall(function()
                if matches(p,selection(true)) then clear_preview(); fuse_abilities(p.items,p.plan.key,p.plan.price) end
            end,debug.traceback)
            if not ok then log_error(err) end
            clear_busy()
        elseif pending==p.game then clear_busy() end
        return true
    end}))
end
local function make_visual(area,key,w,h,on_click,in_place)
    local c=assert(G.P_CENTERS[key],'Comodin no registrado: '..tostring(key))
    local x,y=0,0
    if in_place and area.T then x=area.T.x+(area.T.w-w)/2;y=area.T.y+(area.T.h-h)/2 end
    local card=Card(x,y,w,h,nil,c,{bypass_discovery_center=true,bypass_discovery_ui=true,bypass_lock=true})
    card.jfus_preview=true; area:emplace(card)
    card.states.drag.can=false; card.states.click.can=true
    card.click=function() if on_click then on_click() end end
    return card
end
local function build_preview(p)
    local warning=p.blocked or (p.plan and p.plan.error)
    if warning then p.plan=nil end
    local count=#p.keys
    local scale=math.min(.72,3.3/(count+(p.plan and 1 or 0)+.01))
    local w,h=G.CARD_W*scale,G.CARD_H*scale
    local nodes,cols={},{}
    local function group(area,title,caption,colour)
        local label=text(caption,.26,colour)
        label.config.maxw=math.max(area.T.w,2.8)
        cols[#cols+1]={n=G.UIT.C,config={align='cm',padding=.03},nodes={
            row({text(title,.29,G.C.WHITE)}),tray({row({{n=G.UIT.O,config={object=area,align='cm'}}})}),row({label})}}
    end
    if count>0 then
        local area=CardArea(0,0,(w+.14)*count,h+.08,{card_limit=count,type='shop',card_w=w,highlight_limit=0})
        p.area=area
        for _,k in ipairs(p.keys) do
            local key=k
            local card=make_visual(area,key,w,h,function()confirm_divine(p,key)end)
            if D.by_key[key] then Art.apply(card,Decks.kind()=='wild' and D.by_key[key].a or item_key(p.items[1])) end
        end
        local one=count==1 and p.keys[1]
        group(area,one and ((D.by_key[one] or {}).name or R.name(one)) or 'Elige resultado',
            one and 'Pulsa para fusionar' or 'Pulsa una carta',G.C.GREEN)
        cols[1].nodes[1].nodes[1].config.maxw=3.6
    end
    if p.plan then
        local plan=p.plan
        local area=CardArea(0,0,w+.14,h+.08,{card_limit=1,type='shop',highlight_limit=0})
        if p.area then p.area2=area else p.area=area end
        local affordable=can_pay(plan.price)
        local card=make_visual(area,plan.key,w,h,function()if affordable then confirm_ability(p)end end)
        card.ability=clone(R.ability(plan.a))
        card.jfus_parts={{key=R.key(plan.b),ability=clone(R.ability(plan.b))}}
        if Art and Art.apply_pair then Art.apply_pair(card,R.key(plan.a),R.key(plan.b)) end
        group(area,'2 habilidades', (affordable and 'Fusionar · ' or 'Falta dinero · ')..(plan.price==0 and 'Gratis' or '$'..plan.price),affordable and G.C.GREEN or G.C.RED)
    end
    if #cols>0 then nodes[1]=row(cols)
    else warning=warning or (Lineage.active() and 'Necesitas el Legendario del linaje y una fusión disponible' or 'Sin receta disponible en este modo') end
    if warning then
        local msg=text(warning,.27,G.C.RED);msg.config.maxw=7
        nodes[#nodes+1]=row({msg})
    end
    p.box=UIBox{definition={n=G.UIT.ROOT,config={align='cm',padding=.07,r=.18,colour=menu_colour,
        outline=.045,outline_colour={.69,.76,.77,1},emboss=.06},nodes=nodes},
        config={align='bm',major=G.jokers,offset={x=0,y=.18},bond='Strong',can_collide=false}}
end
local function refresh()
    local items=selection()
    if not items then clear_preview(); return end
    if matches(preview,items) then return end
    clear_preview()
    local p={items=items,owner=G.jokers,game=G.GAME,sig=signature(items)}; preview=p
    local ok,err=pcall(function()
        p.blocked=fusion_block(items)
        if p.blocked then p.keys={};build_preview(p);return end
        if cfg.ability_mode and cfg.divine_mode and not Lineage.active() and not Decks.restricted() then
            p.plan=ability_plan(items); p.keys=resolve(items)
        elseif cfg.ability_mode and not cfg.divine_mode and not Lineage.active() and not Decks.restricted() then
            p.plan=ability_plan(items); p.keys={}
        else p.keys=resolve(items) end
        build_preview(p)
    end)
    if not ok then pcall(dispose,p); p.box=nil; p.area=nil; log_error(err) end
end
local function raise_limit(area)
    if area and area==G.jokers and area.config then area.config.highlighted_limit=two_only() and 2 or 4 end
end
-- Retain native selection, dragging and sell buttons. Only raise joker limit.
local old_highlight=CardArea.add_to_highlighted
CardArea.add_to_highlighted=function(self,card,...)
    raise_limit(self)
    if self==G.jokers then
        local n=0; for _ in pairs(reserve_ui.selected) do n=n+1 end
        if n>0 and #(self.highlighted or {})+n>=(two_only() and 2 or 4) and not card.highlighted then return end
    end
    local was=card.highlighted
    local ret=old_highlight(self,card,...)
    if self==G.jokers and not was and card.highlighted then mark_order(card) end
    return ret
end
local old_update=Game.update
Game.update=function(self,dt,...)
    local result=old_update(self,dt,...)
    if G.STAGE==G.STAGES.RUN then raise_limit(G.jokers) end
    refresh()
    return result
end
-- Reset transient preview on new/loaded runs; no objects are serialized.
local old_reset=mod.reset_game_globals
mod.reset_game_globals=function(run_start)
    if old_reset then old_reset(run_start) end
    if run_start then clear_preview(); clear_busy(); selection_order=setmetatable({},{__mode="k"}); selection_clock=0 end
end

-- Catalogue: native modal layer, cards and recipe arrows. It uses
-- the same graph as actual fusions, never a separate set of illustrative recipes.
browser={page=1, target=nil, variant=1, history={}, box=nil, owner=nil, game=nil, open=false, areas={}}
local reward_ui={head=nil,deferred=nil,game=nil,state=nil,wait=0,label='Premios'}
local function defer_rewards()
    reward_ui.game=G.GAME;reward_ui.head=(G.GAME.jfus_choices or {})[1];reward_ui.deferred=reward_ui.head;reward_ui.state=G.STATE;reward_ui.wait=0
end
local function destroy_catalog(rebuild)
    if browser.box and G.OVERLAY_MENU==browser.box then
        if not rebuild and G.FUNCS.exit_overlay_menu then G.FUNCS.exit_overlay_menu() else G.OVERLAY_MENU=nil end
    end
    if not rebuild and browser.modal then browser.modal=false; if not G.OVERLAY_MENU and G.SETTINGS then G.SETTINGS.paused=false; if G.CONTROLLER and G.CONTROLLER.mod_cursor_context_layer then G.CONTROLLER:mod_cursor_context_layer(-1000) end end end
    if browser.box and registered(G.I and G.I.UIBOX,browser.box) then pcall(function() browser.box:remove() end) end
    for _,area in ipairs(browser.areas) do
        if registered(G.I and G.I.CARDAREA,area) then pcall(function() area:remove() end) end
    end
    browser.box=nil; browser.areas={}
end
local draw_catalog
local function queue_draw()
    -- Rebuild on the next event so the clicked Card/UIElement is not destroyed during its callback.
    if not browser.open or browser.queued then return end
    browser.queued=true
    G.E_MANAGER:add_event(Event({trigger='immediate',timer='REAL',no_pause=true,blockable=false,func=function()
        browser.queued=false
        if browser.open and browser.game==G.GAME and browser.owner==G.jokers and (not G.OVERLAY_MENU or G.OVERLAY_MENU==browser.box) then
            local ok,err=xpcall(draw_catalog,debug.traceback)
            if not ok then if browser.choices then defer_rewards() end;destroy_catalog(); browser.open=false; log_error(err) end
        end
        return true
    end}))
end
local build_path=assert(SMODS.load_file('lineage_path.lua'))()
local search_catalog,resolve_pair=assert(SMODS.load_file('catalog_index.lua'))()(engine,D,cfg,Lineage,Decks)
local review_keys
local function catalog_view(key,uses)
    if not browser.open or browser.choices or not key then return end
    if browser.target==key and browser.search and browser.search.uses==uses then return end
    local h=browser.history
    if #h>=24 then table.remove(h,1) end
    h[#h+1]={key=browser.target,variant=browser.variant,page=browser.page,tier=browser.tier,search=browser.search}
    local from_list=not browser.target and browser.tier==5 and D.by_key[key] and not uses
    browser.target=key;browser.variant=1;browser.god_message=nil
    browser.search=search_catalog(browser.graph,key,uses,browser.trace)
    if from_list then
        local q=browser.search;local rows={};local selected_index=nil
        for _,id in ipairs(review_keys()) do
            local d=D.by_key[id]
            if d then rows[#rows+1]={a=d.a,b=d.b,key=id};if id==key then selected_index=#rows end end
        end
        if selected_index then q.rows=rows;q.done=true;q.paused=false;q.collection=true;browser.variant=selected_index end
    end
    queue_draw()
end
local function catalog_click(key) catalog_view(key,false) end
review_keys=function()return D.keys(cfg.include_modded) end
-- A single native collection area keeps the three hit targets together.
-- The array is in recipe order even if the host reorders area.cards on hover.
local function recipe_strip(recipe,key,factor)
    local ids=recipe and {recipe.a,recipe.b,recipe.key} or {key}
    local w,h=G.CARD_W*.94*factor,G.CARD_H*.94*factor
    local gap=.16*factor
    local area=CardArea(0,0,#ids*(w+gap)+gap,h+.41*factor,
        {card_limit=#ids,type='shop',collection=true,highlight_limit=0,card_w=w})
    browser.areas[#browser.areas+1]=area
    local previews,missing={},{}
    for i,id in ipairs(ids) do
        if G.P_CENTERS[id] then
            local card=make_visual(area,id,w,h,function() catalog_click(id) end)
            card.jfus_catalog_key=id
            previews[i]=card
            if i==3 and D.by_key[id] then Art.apply(card,Decks.kind()=='wild' and D.by_key[id].a or recipe.a) end
        else
            missing[#missing+1]=tostring(id)
        end
    end
    local align=area.align_cards
    function area:align_cards(...)
        if align then align(self,...) end
        if not self.T then return end
        for i=1,#ids do
            local c=previews[i]
            if c and c.area==self and c.T then
                local offset=i-(#ids+1)/2
                c.T.x=self.T.x+(self.T.w-w)/2+offset*(w+gap)
                c.T.y=self.T.y+(self.T.h-h)/2+(math.abs(offset)-.5)*.15*factor
                c.T.r=offset*.073
            end
        end
    end
    local strip=row({{n=G.UIT.O,config={object=area,align='cm'}}})
    strip.config.padding=.04
    if #missing>0 then
        local note=text('No disponible · '..table.concat(missing,', '),.24,G.C.GOLD)
        note.config.maxw=7
        return row({{n=G.UIT.C,config={align='cm'},nodes={strip,row({note})}}})
    end
    return strip
end
-- Only intercept an actual right press over a card. Do not replace Card.click
-- on an owned Joker, or touch selection, sale, drag or hover callbacks.
if love and love.mousepressed then
 local previous=love.mousepressed
 love.mousepressed=function(x,y,b,...)
  if b==2 and G.CONTROLLER and not (G.CONTROLLER.dragging and G.CONTROLLER.dragging.target) then
   local hit=G.CONTROLLER.hovering and G.CONTROLLER.hovering.target
   local function hovered(c)
    return hit==c or (c.states and c.states.hover and c.states.hover.is)
   end
   if browser.open and not browser.choices and browser.box and G.OVERLAY_MENU==browser.box then
    for _,area in ipairs(browser.areas) do for _,c in ipairs(area.cards or {}) do
     if c.jfus_catalog_key and hovered(c) then catalog_view(c.jfus_catalog_key,not D.by_key[c.jfus_catalog_key]);return end
    end end
   elseif not browser.open and not busy and allowed() and not G.OVERLAY_MENU and not G.SETTINGS.paused then
    for _,c in ipairs(G.jokers.cards) do
     if owned(c) and hovered(c) then
      local key=center(c).key
      G.FUNCS.jfus_catalog_open()
      if browser.open then
       local item=browser.graph.cards[key]
       browser.tier=D.by_key[key] and 5 or item and item.tier or 1
       catalog_view(key,not D.by_key[key]);return
      end
     end
    end
   end
  end
  return previous(x,y,b,...)
 end
end
G.FUNCS.jfus_catalog_open=function()
    if not allowed() or busy or not get_graph() then return end
    reserve_ui.selected={}; reserve_ui.dirty=true; browser.labels=nil; browser.open=true; browser.graph=get_graph(); browser.game=G.GAME; browser.owner=G.jokers; browser.target=nil; browser.search=nil; browser.history={}; browser.page=1; browser.variant=1; browser.tier=browser.tier or 1; browser.choices=false; browser.god_message=nil
    clear_preview(); queue_draw()
end
G.FUNCS.jfus_choice_open=function()
    G.FUNCS.jfus_catalog_open(); if browser.open then browser.choices=true; browser.pick=nil; browser.page=1; browser.action_page=1; browser.choice_message=nil; queue_draw() end
end
G.FUNCS.jfus_choice_back=function() browser.choices=false; browser.target=nil; browser.search=nil; browser.page=1; queue_draw() end
G.FUNCS.jfus_catalog_close=function()
    if browser.choices then defer_rewards() end
    browser.open=false
    G.E_MANAGER:add_event(Event({trigger='immediate',timer='REAL',no_pause=true,blockable=false,func=function() if not browser.open then destroy_catalog() end; return true end}))
end
G.FUNCS.jfus_catalog_back=function()
 local h=table.remove(browser.history) or {}
 browser.tier=h.tier or browser.tier;browser.target=h.key;browser.variant=h.variant or 1
 browser.page=h.page or 1;browser.god_message=nil
 browser.search=h.search
 queue_draw()
end
G.FUNCS.jfus_catalog_list=function()
 browser.target=nil;browser.search=nil;browser.history={};browser.god_message=nil;queue_draw()
end
local function catalogue_page_step(delta)
 if browser.search and not browser.choices then
  local q=browser.search
  if delta>0 and browser.variant==#q.rows and q:more() then
   q.advance=browser.variant;queue_draw();return
  end
  q.advance=nil
  local pos=math.max(1,math.min(#browser.search.rows,browser.variant+delta))
  if pos==browser.variant then return end
  browser.variant=pos;browser.god_message=nil
 elseif browser.choices then
  local page=math.max(1,math.min(browser.reward_pages or 1,browser.page+delta))
  if page==browser.page or busy then return end
  browser.pick=nil;browser.page=page;browser.choice_message=nil
 else browser.page=math.max(1,browser.page+delta) end
 queue_draw()
end
G.FUNCS.jfus_catalog_next=function()catalogue_page_step(1)end
G.FUNCS.jfus_catalog_prev=function()catalogue_page_step(-1)end
local function result_key()
 if not browser.open or browser.choices or not browser.search or browser.queued then return end
 local r=browser.search.rows[browser.variant]
 local key=r and r.key or browser.search.done and browser.target
 if key==browser.displayed then return key end
end
-- Revalidate the clicked target and run at execution, not just when drawing the UI.
G.FUNCS.jfus_trace_clear=function()
 G.GAME.jfus_trace_target=nil;browser.trace=nil;save_run_now();queue_draw()
end
G.FUNCS.jfus_trace=function()
 local k=result_key()
 if not k or not (D.by_key[k] or browser.graph.cards[k] and browser.graph.cards[k].tier==4) then return end
 local game=G.GAME
 if game.jfus_trace_target==k then game.jfus_trace_target=nil else game.jfus_trace_target=k end
 browser.trace=nil;save_run_now();queue_draw()
end
local names={'Comunes','Inusuales','Raros','Legendarios','Divinos'}
G.FUNCS.jfus_catalog_tier=function(e)
    browser.tier=e.config.ref_value;browser.page=1;browser.variant=1
    browser.target=nil;browser.displayed=nil;browser.search=nil;browser.history={}
    browser.god_message=nil;browser.labels=nil;queue_draw()
end
local function tier_button(t)
    local active=browser.tier==t
    local colour=(t==5 and G.C.GOLD) or (G.C.RARITY or {})[t] or G.C.BLUE
    local node=button(names[t],'jfus_catalog_tier',active and colour or {0.14,0.20,0.22,1},1.48)
    node.config.ref_value=t
    node.config.minh=.42
    node.nodes[1].config.scale=.28
    if active and t==5 then node.nodes[1].config.colour={.18,.15,.09,1} end
    return node
end
G.FUNCS.jfus_action_prev=function() browser.action_page=math.max(1,(browser.action_page or 1)-1); queue_draw() end
G.FUNCS.jfus_action_next=function() browser.action_page=(browser.action_page or 1)+1; queue_draw() end
G.FUNCS.jfus_boss_action=function(e)
    if busy or not safe_state() or not browser.open or not browser.choices then return end
    local ok,msg=D.advanced.execute(D,e.config.ref_table); browser.choice_message=msg or (ok and "Accion completada" or "Accion no disponible"); if ok then save_run_now() end; queue_draw()
end
local function claim_reward(key,entry)
    if busy or not safe_state() or not browser.open or not browser.choices or (G.GAME.jfus_choices or {})[1]~=entry then return end
    local game=G.GAME;busy=true;pending=game
    G.E_MANAGER:add_event(Event({trigger='immediate',timer='REAL',no_pause=true,blockable=false,func=function()
        if pending==game then
            local ok,err=xpcall(function()
                if G.GAME~=game or not safe_state() or not browser.open or not browser.choices or (game.jfus_choices or {})[1]~=entry then return end
                local success,msg=D.engine.claim(key);browser.choice_message=success and (msg or 'Carta recibida') or msg
                if success then
                    browser.pick=nil;save_run_now();reserve_ui.dirty=true;browser.page=1
                    if msg=='Enviado a la reserva' then reserve_ui.label='Reserva ('..#reserve()..')' end
                    if not (game.jfus_choices or {})[1] then G.FUNCS.jfus_catalog_close();return end
                end
                queue_draw()
            end,debug.traceback)
            clear_busy();if not ok then log_error(err) end
        end
        return true
    end}))
end
G.FUNCS.jfus_reward_select=function(e) local r=e.config.ref_table; if r then claim_reward(r.key,r.entry) end end
local function pick_reward(r)
    if busy or browser.queued or not browser.open or not browser.choices or r.page~=browser.page or
       (G.GAME.jfus_choices or {})[1]~=r.entry then return end
    browser.pick=r;browser.choice_message=nil;queue_draw()
end
G.FUNCS.jfus_reward_tag=function(e)pick_reward(e.config.ref_table)end
G.FUNCS.jfus_reward_confirm=function(e)
    local r=browser.pick
    if busy or browser.queued or not r or e.config.ref_table~=r or r.page~=browser.page then return end
    if (G.GAME.jfus_choices or {})[1]~=r.entry or D.engine.choice_keys(r.entry)[r.index]~=r.key then
        browser.pick=nil;browser.choice_message='Las opciones cambiaron. Vuelve a elegir.';queue_draw();return
    end
    claim_reward(r.key,r.entry)
end
local function divine_step(delta)
 catalogue_page_step(delta)
end
G.FUNCS.jfus_divine_prev=function()divine_step(-1)end
G.FUNCS.jfus_divine_next=function()divine_step(1)end
if love and love.keypressed then
 local previous=love.keypressed
 love.keypressed=function(key,scan,repeat_key,...)
  if (key=='left' or key=='right') and browser.open and browser.box and browser.box==G.OVERLAY_MENU then
   divine_step(key=='left' and -1 or 1);return
  end
  return previous(key,scan,repeat_key,...)
 end
end
local function collection_row(keys,first,last,scale)
    local w,h=G.CARD_W*scale,G.CARD_H*scale
    local n=last-first+1
    local a=CardArea(0,0,(w+0.12)*math.max(1,n),h+0.15,{card_limit=math.max(1,n),type='shop',collection=true,highlight_limit=0,card_w=w})
    browser.areas[#browser.areas+1]=a
    for i=first,last do local k=keys[i];local c=make_visual(a,k,w,h,function()catalog_click(k)end);c.jfus_catalog_key=k end
    local nodes={{n=G.UIT.O,config={object=a,align='cm'}}}
    return row(nodes)
end
local chance_ui={label="5%",stats=""}
draw_catalog=function()
    destroy_catalog(true)
    local first=not browser.modal; browser.modal=true
    if G.SETTINGS then G.SETTINGS.paused=true end
    local g=assert(get_graph(),'Sin catalogo')
    local room=G.ROOM and G.ROOM.T or {}
    local factor=math.max(.70,math.min(1,(room.h or 11.25)/10.5,(room.w or 20)/15.5))
    local nodes={}
    local detail=not browser.choices and browser.target and browser.search
    if not browser.choices then
        browser.tier=browser.tier or 1
        local header={text('Catálogo de fusiones',.40,G.C.WHITE),button('Cerrar','jfus_catalog_close',G.C.RED,1.35)}
        header[2].nodes[1].config.scale=.28
        if detail then
            local q=browser.search
            if q.done then browser.variant=math.max(1,math.min(browser.variant,#q.rows)) end
            local r=q.rows[browser.variant]
            local k=r and r.key or browser.target
            local title=text((D.by_key[k] and D.by_key[k].name) or R.name(k),.36,G.C.GOLD)
            title.config.maxw=4.9
            header={button('Lista','jfus_catalog_list',G.C.BLUE,1.35),title,button('Cerrar','jfus_catalog_close',G.C.RED,1.35)}
            header[1].nodes[1].config.scale=.28
            header[3].nodes[1].config.scale=.28
        end
        nodes[1]=row(header)
        nodes[2]=row({tier_button(1),tier_button(2),tier_button(3),tier_button(4),tier_button(5)})
    end
    if browser.choices then
        nodes[1]=row({text((G.GAME.jfus_choices or {})[1] and '¡Premio conseguido!' or 'Pactos',.42,G.C.WHITE),button('Después','jfus_catalog_close',G.C.ORANGE,1.55)})
        local entry=(G.GAME.jfus_choices or {})[1]
        local actions=D.advanced.actions(D)
        if entry then for i=#actions,1,-1 do if not actions[i].definition.anytime_actions then table.remove(actions,i)end end end
        if #actions>0 then
            nodes[#nodes+1]=row({text('PACTOS',0.29,G.C.GOLD or G.C.WHITE)})
            local apages=math.max(1,math.ceil(#actions/3)); browser.action_page=math.min(apages,math.max(1,browser.action_page or 1))
            for i=(browser.action_page-1)*3+1,math.min(browser.action_page*3,#actions) do local a=actions[i]; local node=button(a.label,'jfus_boss_action',G.C.PURPLE or G.C.BLUE,3); node.config.ref_table=a; nodes[#nodes+1]=row({node}) end
            if apages>1 then nodes[#nodes+1]=row({button('<','jfus_action_prev',G.C.BLUE,0.6),text('Pactos '..browser.action_page..' / '..apages,0.28),button('>','jfus_action_next',G.C.BLUE,0.6)}) end
        end
        if browser.choice_message and not entry then nodes[#nodes+1]=row({text(browser.choice_message,0.27)}) end
        if not entry then nodes[#nodes+1]=row({text('Recompensas y pactos',0.38,G.C.GREEN),button('Catálogo','jfus_choice_back',G.C.BLUE,1.4)}) end
        if not entry then nodes[#nodes+1]=row({text('No hay recompensas pendientes.',0.31)})
        else
            local keys=D.engine.choice_keys(entry);local per=(entry.rw720==2 or #actions>0 or #keys<=5) and 5 or 10
            local pages=math.max(1,math.ceil(#keys/per));browser.page=math.min(pages,math.max(1,browser.page))
            nodes[#nodes+1]=row({text(entry.pact and '¿Aceptas el pacto?' or 'Elige '..entry.n..(entry.rw720==2 and (entry.n==1 and ' etiqueta' or ' etiquetas') or entry.rw720==45 and ' vale' or entry.n==1 and ' carta' or ' cartas')..(entry.negative and ' · Negativa' or ''),0.39,G.C.GREEN)})
            nodes[#nodes+1]=row({text(tostring(entry.source or 'Divino')..'  ·  '..#(G.GAME.jfus_choices or {})..(#G.GAME.jfus_choices==1 and ' premio pendiente' or ' premios pendientes'),0.28)})
            if entry.pact then
                local decline=button('Rechazar pacto','jfus_reward_select',G.C.RED,2.5)
                decline.config.ref_table={entry=entry,key='jfus_decline_pact'}
                nodes[#nodes+1]=row({decline})
            end
            if entry.rw720==49 or entry.rw720 and #keys==0 then
                local b=button('Pasar','jfus_reward_select',G.C.RED,1.6)
                b.config.ref_table={key='rw720_pass',entry=entry};nodes[#nodes+1]=row({b})
            end
            browser.reward_pages=pages
            local first=(browser.page-1)*per+1
            local last=math.min(#keys,first+per-1)
            local pick=browser.pick
            if pick and (pick.entry~=entry or pick.index<first or pick.index>last or keys[pick.index]~=pick.key) then
                pick=nil;browser.pick=nil
            end
            local tags=G.localization and G.localization.descriptions and G.localization.descriptions.Tag or {}
            local n=last-first+1
            local columns=entry.rw720==2 and 2 or n>5 and math.ceil(n/2) or 5
            local scale=(n>5 and .61 or #actions>0 and .68 or .87)*factor
            local w,h=G.CARD_W*scale,G.CARD_H*scale
            local rows={}
            for start=first,last,columns do
                local cols={}
                for i=start,math.min(last,start+columns-1) do
                    local k=keys[i]
                    local ref={entry=entry,index=i,key=k,page=browser.page}
                    local active=pick and pick.index==i
                    if entry.rw720==2 then
                        local name=(tags[k] or {}).name or (G.P_TAGS[k] or {}).name or k
                        local b=button(type(name)=='string' and name or k,'jfus_reward_tag',active and G.C.GREEN or G.C.BLUE,3.8)
                        b.nodes[1].config.maxw=3.6*factor;b.config.ref_table=ref;cols[#cols+1]=b
                    else
                        local a=CardArea(0,0,w+.08,h+.08,{card_limit=1,type='shop',collection=true,highlight_limit=0,card_w=w})
                        browser.areas[#browser.areas+1]=a
                        local c=make_visual(a,k,w,h,function()pick_reward(ref)end)
                        if entry.negative and c.set_edition then pcall(c.set_edition,c,{negative=true},true,true)end
                        cols[#cols+1]={n=G.UIT.C,config={align='cm',padding=.08,r=.12,colour=active and G.C.GREEN or G.C.CLEAR,
                            outline=active and .05 or nil,outline_colour=G.C.GOLD},nodes={{n=G.UIT.O,config={object=a,align='cm'}}}}
                    end
                end
                rows[#rows+1]=row(cols)
            end
            if #rows>0 then nodes[#nodes+1]=tray(rows) end
            if pages>1 then nodes[#nodes+1]=row({button('<','jfus_catalog_prev',G.C.BLUE,.7),text(browser.page..' / '..pages,.32),button('>','jfus_catalog_next',G.C.BLUE,.7)}) end
            if entry.martellino_alternative then local b=button('Sumar X10 al XMulti','jfus_reward_select',G.C.PURPLE or G.C.BLUE,3);b.config.ref_table={key='jfus_martellino_alternative',entry=entry};nodes[#nodes+1]=row({b}) end
            if #keys>0 then
                local caption='Elige una opción'
                if pick then
                    local center=G.P_CENTERS[pick.key]
                    local name=entry.rw720==2 and (tags[pick.key] or {}).name
                    if center and type(localize)=='function' then
                        local ok,result=pcall(localize,{type='name_text',set=center.set,key=pick.key})
                        if ok and result~='ERROR' then name=result end
                    end
                    caption=entry.pact and 'Aceptar pacto' or type(name)=='string' and ('Recibir · '..name) or 'Recibir premio'
                end
                local b=button(caption,pick and 'jfus_reward_confirm' or nil,pick and G.C.GREEN or {.17,.23,.24,1},4.8)
                b.nodes[1].config.maxw=5.6*factor;b.config.ref_table=pick;b.config.hover=pick~=nil
                nodes[#nodes+1]=row({b})
            end
            if browser.choice_message or #keys==0 then
                local msg=text(browser.choice_message or (D.reworks_only() and 'Sin cartas compatibles con los mods activos.' or 'No hay cartas disponibles. El premio se conserva.'),.28)
                msg.config.maxw=8*factor;nodes[#nodes+1]=row({msg})
            end
        end
    elseif browser.target and browser.search then
        local q=browser.search
        local k=browser.target
        q.shown=#q.rows
        local r=q.rows[browser.variant]
        browser.displayed=r and r.key or q.done and k or nil
        nodes[#nodes+1]=tray({recipe_strip(r,k,factor)})
        if r then
            local counter=browser.variant..' / '..#q.rows..(q.done and '' or q.paused and '+' or ' · buscando…')
            local center=text(counter,.32);center.config.maxw=4.8
            nodes[#nodes+1]=row({button('<','jfus_catalog_prev',G.C.BLUE,.95),center,button('>','jfus_catalog_next',G.C.BLUE,.95)})
        else
            local message=text(not q.done and 'Buscando parejas…' or q.reason or (q.uses and 'Sin combinaciones como ingrediente' or 'Sin recetas para obtener este comodín'),.28)
            message.config.maxw=7.6
            nodes[#nodes+1]=row({message})
        end
    else
        browser.target=nil;browser.displayed=nil
        local keys=browser.tier==5 and review_keys() or (g.pools[browser.tier] or {}); local pages=math.max(1,math.ceil(#keys/10)); browser.page=math.min(pages,math.max(1,browser.page))
        local grid={}
        for r=0,1 do
            local first=(browser.page-1)*10+r*5+1;local last=math.min(first+4,#keys)
            if first<=last then grid[#grid+1]=collection_row(keys,first,last,0.64*factor) end
        end
        if #grid>0 then nodes[#nodes+1]=tray(grid) end
        nodes[#nodes+1]=row({button('<','jfus_catalog_prev',G.C.BLUE,0.6),text((browser.tier==5 and 'Divinos: '..#keys..' | ' or '')..'Pagina '..browser.page..' / '..pages,0.32),button('>','jfus_catalog_next',G.C.BLUE,0.6)})
        nodes[#nodes+1]=row({text('Izquierdo · receta     Derecho · combinaciones',0.29)})
    end
    if browser.target and not browser.choices and browser.displayed then
        local id=browser.displayed
        local function small(label,action,colour,value)
         local b=button(label,action,colour,1.15)
         b.nodes[1].config.scale=.26;b.config.ref_value=value
         return b
        end
        local controls={}
        if D.by_key[id] or g.cards[id] and g.cards[id].tier==4 then
         local active=G.GAME.jfus_trace_target==id
         controls[#controls+1]=small(active and 'Quitar ruta' or 'Tachar ruta','jfus_trace',active and G.C.RED or G.C.BLUE)
        end
        if #controls>0 then nodes[#nodes+1]=row(controls) end
    end
    if not browser.choices and G.GAME.jfus_trace_target then
     local job=browser.trace
     local id=G.GAME.jfus_trace_target
     local name=D.by_key[id] and D.by_key[id].name or R.name(id)
     local label=text((job and job.done and (job.valid and 'Ruta · ' or 'Sin ruta completa · ') or 'Calculando ruta · ')..name,.25,G.C.GOLD)
     label.config.maxw=6
     nodes[#nodes+1]=row({label,button('Quitar','jfus_trace_clear',G.C.RED,1)})
    end
    if not browser.choices then
        local back=button('Atrás',detail and 'jfus_catalog_back' or 'jfus_catalog_close',G.C.ORANGE or {1,.58,.04,1},detail and 8.7 or math.max(8.7,5*(G.CARD_W*.64+.12)))
        back.config.minh=.54
        back.config.r=.15
        back.nodes[1].config.scale=.37
        nodes[#nodes+1]=row({back})
    end
    do
        local function compact(node)
            local c=node.config
            if node.n==G.UIT.T then c.scale=c.scale*factor;c.maxw=c.maxw or 8*factor
            elseif node.n~=G.UIT.O then
                if c.padding then c.padding=math.min(.085,c.padding)*factor end
                if c.minw then c.minw=c.minw*factor end
                if c.minh then c.minh=c.minh*factor end
            end
            for _,child in ipairs(node.nodes or {})do compact(child)end
        end
        for _,node in ipairs(nodes)do compact(node)end
    end
    local definition={n=G.UIT.ROOT,config={align='cm',padding=.13,r=.23,colour=menu_colour,
        outline=.055,outline_colour={.69,.76,.77,1},emboss=.08},nodes=nodes}
    local config={align='cm',offset={x=0,y=0},major=G.ROOM_ATTACH or G.ROOM,bond='Weak',can_collide=true,no_esc=false}
    if first and G.FUNCS.overlay_menu then
        G.FUNCS.overlay_menu{definition=definition,config=config}; browser.box=G.OVERLAY_MENU; browser.modal=true
    else
        browser.box=UIBox{definition=definition,config=config}; G.OVERLAY_MENU=browser.box; browser.modal=true
    end
    if G.SETTINGS then G.SETTINGS.paused=true end
    -- Object nodes attach the preview CardAreas to the overlay. Do not draw them
    -- in the background pass or allow underlying gameplay cards to overpaint it.
    for _,area in ipairs(browser.areas) do area.jfus_catalog_layer=true end
    if G.CONTROLLER then
        local f=G.CONTROLLER.focused; if f and f.target and f.target.area and not f.target.jfus_preview then f.target=nil end
    end
end
local launcher,launcher_owner,launcher_dev
local function dispose_launcher()
    if launcher and registered(G.I and G.I.UIBOX,launcher) then pcall(function() launcher:remove() end) end
    launcher=nil; launcher_owner=nil
end
local function update_catalog(dt)
    local target=G.GAME and G.GAME.jfus_trace_target
    if not target then browser.trace=nil
    elseif G.STAGE==G.STAGES.RUN and G.jokers then
     local graph=get_graph()
     if graph and (not browser.trace or browser.trace.graph~=graph or browser.trace.target~=target) then
      browser.trace=build_path(graph,D,resolve_pair,target)
     end
     if browser.trace and not browser.trace.done then
      browser.trace:step()
      if browser.trace.done and browser.open then
       if browser.trace.valid and browser.search and not browser.search.uses and browser.target==target then
        browser.search=search_catalog(graph,target,false,browser.trace);browser.variant=1
       end
       queue_draw()
      end
     end
    end
    local q=browser.open and browser.search
    if q and not q.done and not q.paused and browser.box==G.OVERLAY_MENU and not browser.choices then
        local ok,err=pcall(q.step,q,768)
        if not ok then q.done=true;q.reason='Búsqueda interrumpida';log_error(err) end
        q.elapsed=(q.elapsed or 0)+(G.real_dt or dt or 0)
        if q.advance and #q.rows>q.advance then browser.variant=q.advance+1;q.advance=nil;browser.god_message=nil;queue_draw() end
        if q.done or q.paused or (#q.rows~=(q.shown or 0) and q.elapsed>.35) then q.elapsed=0;queue_draw() end
    end
    if G.GAME and G.STAGE==G.STAGES.RUN then chance_ui.label=string.format("%.1f%%",L.chance()*100) end
    if browser.open and browser.modal and browser.box and G.OVERLAY_MENU~=browser.box then if browser.choices then defer_rewards() end;browser.open=false; destroy_catalog() end
    if not allowed() then
        if browser.open then browser.open=false; destroy_catalog() end
        dispose_launcher(); return
    end
    if browser.open and (browser.owner~=G.jokers or browser.game~=G.GAME or browser.graph~=get_graph()) then browser.open=false; destroy_catalog() end
    local head=(G.GAME.jfus_choices or {})[1]
    if reward_ui.game~=G.GAME then reward_ui.game=G.GAME;reward_ui.head=nil;reward_ui.deferred=nil;reward_ui.wait=0 end
    if head~=reward_ui.head or (reward_ui.deferred and reward_ui.state~=G.STATE) then reward_ui.head=head;reward_ui.deferred=nil;reward_ui.wait=0 end
    reward_ui.label=#(G.GAME.jfus_choices or {})>0 and ('Premios ('..#G.GAME.jfus_choices..')') or 'Pactos'
    if head and not browser.open and not busy and not G.OVERLAY_MENU and head~=reward_ui.deferred and not (G.CONTROLLER and (G.CONTROLLER.locked or (G.CONTROLLER.dragging and G.CONTROLLER.dragging.target))) and not (G.GAME.STOP_USE and G.GAME.STOP_USE>0) then
        reward_ui.wait=reward_ui.wait+(dt or 0)
        if reward_ui.wait>=0.30 then reward_ui.wait=0;G.FUNCS.jfus_choice_open() end
    else reward_ui.wait=0 end
    if launcher_owner~=G.jokers then
        
        dispose_launcher(); launcher_owner=G.jokers
        local ok,err=pcall(function()
            local function small(label,action,colour)
                return {n=G.UIT.C,config={align='cm',padding=0.055,minw=0.95,r=0.07,hover=true,shadow=true,colour=colour,button=action},nodes={text(label,0.25)}}
            end
            launcher=UIBox{definition={n=G.UIT.ROOT,config={align='cm',padding=0.015,colour=G.C.CLEAR},nodes={{n=G.UIT.R,config={align='cm',padding=0.025},nodes={small('Catálogo','jfus_catalog_open',G.C.BLUE),{n=G.UIT.C,config={align='cm',padding=0.055,minw=0.95,r=0.07,hover=true,shadow=true,colour=G.C.BLUE,button='jfus_reserve_toggle'},nodes={{n=G.UIT.T,config={ref_table=reserve_ui,ref_value='label',scale=0.25,colour=G.C.WHITE}}}},{n=G.UIT.C,config={align='cm',padding=0.055,minw=0.95,r=0.07,hover=true,shadow=true,colour=G.C.PURPLE or G.C.BLUE,button='jfus_choice_open'},nodes={{n=G.UIT.T,config={ref_table=reward_ui,ref_value='label',scale=0.25,colour=G.C.WHITE}}}},{n=G.UIT.T,config={ref_table=chance_ui,ref_value='label',scale=0.24,colour=G.C.PURPLE or G.C.WHITE}}}}}},config={align='tm',major=G.jokers,offset={x=0,y=-0.025},bond='Strong',can_collide=true}}
        end)
        if not ok then log_error(err) end
    end
end
local prev_update=Game.update
Game.update=function(self,dt,...)
    local result=prev_update(self,dt,...)
    if browser.open then clear_preview() end
    update_catalog(dt)
    return result
end
local prev_reset=mod.reset_game_globals
mod.reset_game_globals=function(run_start)
    if prev_reset then prev_reset(run_start) end
    if run_start then
        browser.open=false; browser.queued=false; destroy_catalog(); dispose_launcher(); scans={}; graph=nil; graph_game=nil; graph_settings=nil; graph_error=nil
    end
end
-- Integrated reserve: keep the actual consumable area and its cards intact.
-- A separate native CardArea only displays inactive snapshots.
local function transfer_allowed()
    return reserve_ui.open and allowed() and not busy and not browser.open and
        (G.STATE==G.STATES.SHOP or G.STATE==G.STATES.BLIND_SELECT)
end
-- Transient visual origins only: never serialize drag coordinates or add a
-- second live Joker. Native Moveable interpolation moves VT toward T.
local reserve_origins=setmetatable({},{__mode='k'})
local function capture_pose(card)
    if not card then return end
    local pose={};local visual,target=card.VT or {},card.T or {}
    for _,k in ipairs({'x','y','w','h','r','scale'}) do
        local v=visual[k]
        if type(v)~='number' or v~=v or math.abs(v)==math.huge then v=target[k] end
        if type(v)=='number' and v==v and math.abs(v)<math.huge then pose[k]=v end
    end
    if pose.x and pose.y then return pose end
end
local function start_at(card,pose)
    if not (card and card.VT and pose) then return end
    -- T remains the destination calculated by the receiving CardArea.
    -- Preserve visible size and rotation as well as the grab offset.
    for _,k in ipairs({'x','y','w','h','r','scale'}) do
        if pose[k]~=nil and (k=='x' or k=='y' or card.VT[k]~=nil) then card.VT[k]=pose[k] end
    end
end
local hidden=setmetatable({},{__mode='k'})
local function hide(obj)
    if not obj or not obj.states then return end
    local st=obj.states
    if not hidden[obj] then
        local saved={visible=st.visible,can={}};hidden[obj]=saved
        for _,k in ipairs({'collide','click','hover','drag','focus'}) do if st[k] then saved.can[k]=st[k].can end end
        if st.hover and st.hover.is and obj.stop_hover then pcall(obj.stop_hover,obj) end
    end
    st.visible=false
    for _,k in ipairs({'collide','click','hover','drag','focus'}) do if st[k] then st[k].can=false;st[k].is=false end end
end
local function show_hidden()
    for obj,saved in pairs(hidden) do
        if obj.states and not obj.REMOVED and not obj.removed then
            obj.states.visible=saved.visible
            for k,v in pairs(saved.can) do if obj.states[k] then obj.states[k].can=v end end
        end
        hidden[obj]=nil
    end
end
local function hide_consumables()
    local a=G.consumeables;if not a then return end
    hide(a)
    for _,c in ipairs(a.cards or {}) do hide(c);for _,k in ipairs({'use_button','sell_button','price','buy_button','buy_and_use_button'}) do if c.children then hide(c.children[k]) end end end
    for _,c in pairs(a.children or {}) do if type(c)=='table' then hide(c) end end
end
-- Some mods draw their card areas directly, so also guard the native draw path.
if CardArea.draw then local draw=CardArea.draw;CardArea.draw=function(self,...) if hidden[self] then return end;return draw(self,...) end end
if Card.draw then
 local draw=Card.draw
 Card.draw=function(self,layer,...)
  if hidden[self] then return end
  local result=draw(self,layer,...)
  local path=browser.trace
  if path and path.valid and (not layer or layer=='both' or layer=='card') and self.facing~='back' and self.VT then
   local k=self.jfus_catalog_key or (center(self) or {}).key
   local n=path.counts[k]
   if n then
    local lg=love.graphics
    local v,u=self.VT,G.TILESCALE*G.TILESIZE
    local w,h=v.w*u*.38,v.h*u*.38
    lg.push('all')
    lg.translate((v.x+v.w/2)*u,(v.y+v.h/2)*u);lg.rotate(v.r or 0)
    lg.setColor(.16,.06,.08,.9);lg.setLineWidth(u*.12);lg.line(-w,h,w,-h)
    lg.setColor(1,.3,.27,.95);lg.setLineWidth(u*.065);lg.line(-w,h,w,-h)
    if n>1 then lg.print('x'..n,-w,-h) end
    lg.pop()
   end
  end
  return result
 end
end
local function dispose_reserve()
    if reserve_ui.box and registered(G.I and G.I.UIBOX,reserve_ui.box) then pcall(function() reserve_ui.box:remove() end) end
    if reserve_ui.area and registered(G.I and G.I.CARDAREA,reserve_ui.area) then pcall(function() local a=reserve_ui.area;if a.children and a.children.area_uibox and registered(G.I and G.I.UIBOX,a.children.area_uibox)then a.children.area_uibox:remove();a.children.area_uibox=nil end;a:remove() end) end
    reserve_ui.box=nil;reserve_ui.area=nil;reserve_ui.visuals={}
end
local function close_reserve()
    dispose_reserve();show_hidden();reserve_origins=setmetatable({},{__mode='k'});reserve_ui.label='Reserva';reserve_ui.anchor=nil
end
local function message(msg,card)
    reserve_ui.message=msg;reserve_ui.message_at=G.TIMERS and G.TIMERS.REAL or 0
    if card and not card.removed and not card.REMOVED then pcall(notify,card,msg,G.C.RED) end
end
local function slot_passive(card)
    local d=D.by_key[center(card) and center(card).key]
    if not d or not d.passive or card.debuff then return 0 end
    local ok,p=pcall(d.passive,clone((card.ability or {}).extra or {}),card)
    if not ok then return nil end
    return type(p)=='table' and (p.joker_slots or 0) or 0
end
local function unknown_lifecycle(card)
    local c=center(card);if not c or D.by_key[c.key] then return false end
    -- Foreign hooks are arbitrary code. Avoid executing them as a speculative capacity test.
    return type(rawget(c,'remove_from_deck'))=='function' or type(rawget(c,'add_to_deck'))=='function'
end
local function sync_limits()
    D.engine.reconcile(D)
    if G.jokers and G.jokers.handle_card_limit then G.jokers:handle_card_limit() end
end
local function store_one(c,origin)
    if not transfer_allowed() then message('Solo en tienda o al elegir ciega',c);return false end
    if not owned(c) then return false end
    if #reserve()>=reserve_limit then message('Reserva llena',c);return false end
    if c.debuff or c.added_to_deck==false then message('No se puede mover un comodin desactivado',c);return false end
    if unknown_lifecycle(c) then message('No se puede mover: habilidad especial de inventario',c);return false end
    sync_limits()
    local passive=slot_passive(c)
    if passive==nil then message('No se pudo comprobar sus espacios',c);return false end
    local ok,why=Guard.can_remove(G.jokers,c,passive)
    if not ok then message(why,c);return false end
    origin=origin or capture_pose(c)
    local entry=snapshot(c)
    -- Keep the live card until the removal succeeds; never erase the only copy.
    local index;for i,v in ipairs(G.jokers.cards) do if v==c then index=i;break end end
    local ok,err=pcall(function()
        c:remove_from_deck();G.jokers:remove_card(c);sync_limits()
        if #G.jokers.cards>Guard.limit(G.jokers) then error('Capacidad insuficiente tras retirar el comodin') end
    end)
    if not ok then
        -- Reattach the same card if an unexpected external capacity change occurs.
        local restored,why=pcall(function()
            if not c.added_to_deck then c:add_to_deck() end
            if not owned(c) then G.jokers:emplace(c) end
            for i,v in ipairs(G.jokers.cards)do if v==c and index and i~=index then table.remove(G.jokers.cards,i);table.insert(G.jokers.cards,math.min(index,#G.jokers.cards+1),c);break end end
            if G.jokers.set_ranks then G.jokers:set_ranks() end;sync_limits()
        end)
        if not restored then log_error(why) end
        log_error(err);message('No se puede mover: hay espacios de comodin ocupados.',c);return false
    end
    reserve()[#reserve()+1]=entry
    reserve_origins[entry]=origin
    c:remove()
    reserve_ui.selected={};reserve_ui.dirty=true;clear_preview();save_run_now()
    return true
end
local function restore_one(e,origin)
    if not transfer_allowed() then message('Solo en tienda o al elegir ciega');return false end
    if not e or not valid_item(e) then return false end
    origin=origin or capture_pose(reserve_ui.visuals and reserve_ui.visuals[e])
    if Decks then local permitted,why=Decks.can_restore(e);if not permitted then message(why);return false end end
    sync_limits()
    local new
    local ok,err=pcall(function()
        new=Card(0,0,G.CARD_W,G.CARD_H,nil,G.P_CENTERS[e.key],{bypass_discovery_center=true,bypass_discovery_ui=true,bypass_lock=true})
        new.jfus_preview=true;new:load(clone(e.data));new.jfus_preview=true;new.added_to_deck=false;new.highlighted=false
        local passive=slot_passive(new);if passive==nil then error('No se pudo comprobar sus espacios') end
        -- A previously stored third-party card may have an unknown slot hook.
        -- Only use its explicit edition allowance to enter; never assume bonus slots.
        local can,why=Guard.can_add(G.jokers,new,passive)
        if not can then message(why);return end
        new.jfus_preview=nil;new:add_to_deck();G.jokers:emplace(new);assert(owned(new))
        sync_limits();assert(#G.jokers.cards<=Guard.limit(G.jokers),"Capacidad insuficiente tras activar")
        if G.jokers.align_cards then G.jokers:align_cards() end
    end)
    if not ok or not owned(new) then
        if new then pcall(function() if new.added_to_deck then new:remove_from_deck() end;if new.area then new.area:remove_card(new) end;new:remove() end) end
        if not ok then sync_limits();log_error(err);message('No se pudo recuperar el comodin') end
        return false
    end
    start_at(new,origin)
    remove_stored(e);reserve_origins[e]=nil;reserve_ui.selected={};clear_preview();save_run_now();return true
end
local function attempt(fn,card,origin)
    local ok,result=pcall(fn,card,origin)
    if not ok then log_error(result);message('No se pudo completar el movimiento');reserve_ui.dirty=true end
    return ok and result
end
G.FUNCS.jfus_reserve_toggle=function()
    if not allowed() or busy or browser.open then return end
    reserve_ui.open=not reserve_ui.open;reserve_ui.dirty=true;reserve_ui.message=''
    if not reserve_ui.open then reserve_ui.selected={};close_reserve();clear_preview() elseif G.consumeables and G.consumeables.unhighlight_all then G.consumeables:unhighlight_all() end
end
G.FUNCS.jfus_reserve_clear=function() reserve_ui.selected={};reserve_ui.dirty=true end
G.FUNCS.jfus_reserve_store=function()
    local list={};for _,c in ipairs(G.jokers.highlighted or {}) do if owned(c) then list[#list+1]=c end end
    if #list==0 then message('Selecciona un comodin activo');return end
    for _,c in ipairs(list) do if not attempt(store_one,c) then break end end
end
G.FUNCS.jfus_reserve_restore=function()
    local list={};for _,e in ipairs(reserve()) do if reserve_ui.selected[e] then list[#list+1]=e end end
    if #list==0 then message('Selecciona un comodin reservado');return end
    for _,e in ipairs(list) do if not attempt(restore_one,e) then break end end
end
G.FUNCS.jfus_reserve_sell=function()
    if not transfer_allowed() then message('Solo en tienda o al elegir ciega');return end
    local e;for _,v in ipairs(reserve()) do if reserve_ui.selected[v] then if e then message('Selecciona solo un comodin para vender');return end;e=v end end
    if not e or not valid_item(e) then message('Selecciona un comodin reservado');return end
    if D.rework.extension and not D.rework.extension.can_sell_key(e.key) then message('Solo puedes venderlo durante la ciega pequeña');return end
    if e.data.ability and e.data.ability.eternal then message('No se puede vender un comodin eterno');return end
    local visual=reserve_ui.visuals[e];if not visual then message('Selecciona una carta de esta pagina');return end
    local cost=e.sell_cost or e.data.sell_cost or visual.sell_cost
    if cost==nil or type(ease_dollars)~='function' then message('No se pudo calcular el precio');return end
    -- Remove the entry first so a sale cannot be repeated by another click.
    remove_stored(e);clear_preview()
    local ok,err=pcall(function()
        ease_dollars(cost,true)
        -- Notify active Jokers; the sold snapshot itself is inactive.
        if SMODS.calculate_context then SMODS.calculate_context({selling_card=true,card=visual}) end
    end)
    if not ok then log_error(err) end
    save_run_now();message('Vendido')
end
local function select_entry(e)
    if busy then return end
    if reserve_ui.selected[e] then reserve_ui.selected[e]=nil
    else
        local n=#(G.jokers.highlighted or {});for _ in pairs(reserve_ui.selected) do n=n+1 end
        if n>=2 then return end
        reserve_ui.selected[e]=true;mark_order(e)
    end
    -- Keep the same physical view while clicking; no destruction of the clicked card.
    local v=reserve_ui.visuals[e];if v then v.highlighted=not not reserve_ui.selected[e];if v.area and v.area.align_cards then v.area:align_cards() end end
end
local function draw_reserve()
    local anchor=assert(G.consumeables,'Zona de consumibles no disponible');local t=anchor.T
    local list=reserve();local area=reserve_ui.area
    local h=math.min(G.CARD_H*0.88,t.h-0.05);local w=h*G.CARD_W/G.CARD_H
    if not area then
        area=CardArea(t.x,t.y,t.w,t.h,{card_limit=math.max(1,#list),card_w=w,type='joker',highlight_limit=0,fixed_limit=true})
        reserve_ui.area=area;reserve_ui.anchor=anchor;reserve_ui.visuals={}
        if area.children and not area.children.area_uibox then
            area.children.area_uibox=UIBox{definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.CLEAR,padding=0},nodes={{n=G.UIT.R,config={align='cm',minw=t.w,minh=t.h,colour=menu_colour,r=0.12,padding=0},nodes={}}}},config={align='cm',major=area,parent=area,bond='Strong',can_collide=false}}
            if area.children.area_uibox.states and area.children.area_uibox.states.collide then area.children.area_uibox.states.collide.can=false end
        end
    end
    area.config.card_limit=math.max(1,#list)
    local keep,new_cards={},{};for _,e in ipairs(list)do keep[e]=true end
    for e,c in pairs(reserve_ui.visuals)do if not keep[e] then reserve_ui.visuals[e]=nil;c:remove() end end
    for _,e in ipairs(list) do
        if not reserve_ui.visuals[e] and G.P_CENTERS[e.key] then
            local c=make_visual(area,e.key,w,h,function()select_entry(e)end,true)
            new_cards[#new_cards+1]=c
            c.jfus_reserve_entry=e;reserve_ui.visuals[e]=c
            if e.data.ability then c.ability=clone(e.data.ability) end
            if e.data.edition then c.edition=clone(e.data.edition) end
            c.debuff=e.data.debuff or false
            if e.data.jfus_parts then c.jfus_parts=clone(e.data.jfus_parts) end
            if e.data.jfus_pair_art and Art.apply_pair then
                Art.apply_pair(c,e.data.jfus_pair_art.a,e.data.jfus_pair_art.b)
            elseif e.data.jfus_art then Art.apply(c,e.data.jfus_art) end
            if c.set_cost then c:set_cost() end
            c.highlighted=not not reserve_ui.selected[e]
        end
    end
    local order={};for i,e in ipairs(list)do order[e]=i end
    table.sort(area.cards,function(a,b)return (order[a.jfus_reserve_entry] or 0)<(order[b.jfus_reserve_entry] or 0)end)
    for _,c in ipairs(area.cards) do c.states.drag.can=true;c.highlighted=not not reserve_ui.selected[c.jfus_reserve_entry] end
    if area.align_cards then area:align_cards() end
    -- Incoming transfers start at their release pose; ordinary snapshots
    -- (opening the reserve, rewards, loading) still appear in their slot.
    for _,c in ipairs(new_cards)do
        local e=c.jfus_reserve_entry;local origin=reserve_origins[e]
        reserve_origins[e]=nil
        if origin then start_at(c,origin)
        elseif c.VT and c.T then c.VT.x=c.T.x;c.VT.y=c.T.y end
    end
    local function small(label,action,color)
        return {n=G.UIT.C,config={align='cm',padding=0.045,minw=0.30,r=0.06,hover=true,colour=color,button=action},nodes={text(label,0.23)}}
    end
    reserve_ui.count_label='Reserva '..#list..'/'..reserve_limit
    if reserve_ui.box then return end
    local nodes={row({{n=G.UIT.T,config={ref_table=reserve_ui,ref_value='count_label',scale=0.26,colour=G.C.WHITE}}}),
        row({small('Guardar','jfus_reserve_store',G.C.BLUE),small('Activar','jfus_reserve_restore',G.C.GREEN),small('Vender','jfus_reserve_sell',G.C.RED)}),
        row({{n=G.UIT.T,config={ref_table=reserve_ui,ref_value='message',scale=0.20,colour=G.C.WHITE,maxw=3.6}}})}
    reserve_ui.message=reserve_ui.message or ''
    reserve_ui.box=UIBox{definition={n=G.UIT.ROOT,config={align='cm',padding=0.015,colour=G.C.CLEAR},nodes=nodes},config={align='bm',major=anchor,offset={x=0,y=0.02},bond='Strong',can_collide=true}}
end
-- Capture a native drag release in game coordinates. Defer mutation until the
-- controller has finished using the card; the snapshots remain authoritative.
local function queue_transfer(fn,c,origin)
    local game,owner=G.GAME,G.jokers
    G.E_MANAGER:add_event(Event({trigger='immediate',func=function()
        if game==G.GAME and owner==G.jokers and reserve_ui.open then attempt(fn,c,origin) end
        return true
    end}))
end
if Card.stop_drag then
    local old=Card.stop_drag
    Card.stop_drag=function(self,...)
        local p=G.CONTROLLER and G.CONTROLLER.cursor_up and G.CONTROLLER.cursor_up.T
        local drag=reserve_ui.open and reserve_ui.area and self.states and self.states.drag and self.states.drag.is
        local active=drag and owned(self) and Guard.inside(reserve_ui.area.T,p)
        local entry=drag and self.area==reserve_ui.area and self.jfus_reserve_entry and Guard.inside(G.jokers and G.jokers.T,p) and self.jfus_reserve_entry
        -- Read the actual visible transform BEFORE native stop_drag can
        -- return the card to its old area or reset the drag offset.
        local origin=(active or entry) and capture_pose(self)
        local r=old(self,...)
        -- Keep the source visible at the release pose while the immediate
        -- event is pending. On refusal it naturally returns to its old slot.
        if origin then start_at(self,origin) end
        if active then queue_transfer(store_one,self,origin) elseif entry then queue_transfer(restore_one,entry,origin)
        elseif drag and self.area==reserve_ui.area then
            local area=reserve_ui.area;local target=self.jfus_reserve_entry;local list=reserve();local idx
            if Guard.inside(area.T,p) and target and #list>1 then
                for i,e in ipairs(list)do if e==target then idx=i;break end end
                if idx then local n=math.max(1,math.min(#list,math.floor((p.x-area.T.x)/math.max(area.T.w,0.01)*#list)+1));table.remove(list,idx);table.insert(list,n,target);reserve_ui.dirty=true;save_run_now() end
            end
        end
        return r
    end
end
local function update_reserve()
    if reserve_ui.game~=G.GAME then
        close_reserve();reserve_ui.game=G.GAME;reserve_ui.open=false;reserve_ui.selected={};reserve_ui.page=1;reserve_ui.dirty=true;reserve_ui.message=''
    end
    if not allowed() or browser.open or not reserve_ui.open or not G.consumeables or (reserve_ui.anchor and reserve_ui.anchor~=G.consumeables) then
        if not allowed() or browser.open or not G.consumeables or (reserve_ui.anchor and reserve_ui.anchor~=G.consumeables) then reserve_ui.open=false;reserve_ui.selected={};reserve_ui.dirty=true end
        if reserve_ui.area or reserve_ui.box or next(hidden) then close_reserve();reserve_ui.dirty=true end
        return
    end
    reserve_ui.label='Consumibles';hide_consumables()
    local drag=G.CONTROLLER and G.CONTROLLER.dragging and G.CONTROLLER.dragging.target
    if (reserve_ui.dirty or not reserve_ui.area) and not drag then
        reserve_ui.dirty=false
        local ok,err=pcall(draw_reserve)
        if not ok then close_reserve();reserve_ui.open=false;reserve_ui.selected={};log_error(err) end
    end
    if reserve_ui.area then
        local t=G.consumeables.T;local a=reserve_ui.area
        a.T.x=t.x;a.T.y=t.y;a.T.w=t.w;a.T.h=t.h
        for _,c in ipairs(a.cards or {}) do c.states.drag.can=true end
    end
    if reserve_ui.message_at and G.TIMERS and G.TIMERS.REAL-reserve_ui.message_at>3 then reserve_ui.message='';reserve_ui.message_at=nil end
end
local AurochCompat=assert(SMODS.load_file('compat_auroch.lua'))()
local GoldTagsCompat=assert(SMODS.load_file('compat_gold_tags.lua'))()
local DongCompat=assert(SMODS.load_file('compat_dong.lua'))()
local RepetitionsCompat=assert(SMODS.load_file('compat_repetitions.lua'))()
local function repetition_warning(msg)
    if type(sendWarnMessage)=='function' then sendWarnMessage(msg,'JokerFusion') else print('[JokerFusion] '..msg) end
end
local reserve_update=Game.update
Game.update=function(self,dt,...)
    AurochCompat.install(SMODS,log_error)
    GoldTagsCompat.install(SMODS,log_error)
    local dong_ready=DongCompat.install(SMODS)
    if D.dong then D.dong.install() end
    if D.rework and D.rework.extension then D.rework.extension.install() end
    RepetitionsCompat.install(SMODS,repetition_warning)
    local result=reserve_update(self,dt,...);if dong_ready and G.STAGES and G.STAGE==G.STAGES.RUN then DongCompat.sync_native(SMODS) end;if D.dong then if G.STAGES and G.STAGE==G.STAGES.RUN then D.dong.sync_abilities() end;D.dong.retry() end;update_reserve();if update_shader_config then update_shader_config(G.real_dt or dt) end;if Art and Art.update_preview then Art.update_preview(G.real_dt or dt) end;return result
end
local reserve_reset=mod.reset_game_globals
mod.reset_game_globals=function(run_start)
    if run_start then close_reserve();reserve_ui.game=nil;reserve_ui.open=false;reserve_ui.selected={};reserve_ui.page=1;reserve_ui.dirty=true end
    if reserve_reset then reserve_reset(run_start) end
end

