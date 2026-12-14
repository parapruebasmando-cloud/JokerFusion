-- Runtime for additive Joker abilities. Each inherited ability has its own
-- mutable state; it is not an extra Joker in any real CardArea.
return function(A,clone,log_error)
    local R={}
    local proxies=setmetatable({},{__mode='k'})
    local failed=setmetatable({},{__mode='k'})
    local running=setmetatable({},{__mode='k'})
    -- These vanilla abilities depend on the physical card or find_joker/slots.
    local blocked={j_blueprint=true,j_brainstorm=true,j_showman=true,j_ring_master=true,
        j_four_fingers=true,j_shortcut=true,j_smeared=true,j_pareidolia=true,j_splash=true,
        j_oops=true,j_chaos=true,j_credit_card=true,j_turtle_bean=true,j_troubadour=true,
        j_burglar=true,j_drunkard=true,j_merry_andy=true,j_juggler=true,j_tgift=true,
        j_gros_michel=true,j_cavendish=true,j_ice_cream=true,j_popcorn=true,j_ramen=true,
        j_selzer=true,j_seltzer=true,j_diet_cola=true,j_luchador=true,j_mr_bones=true,
        j_invisible=true,j_ceremonial=true,j_dagger=true,j_madness=true,j_ankh=true,
        j_chicot=true,j_luchador=true,j_perkeo=true,j_joker_stencil=true,
        j_trading=true,j_trading_card=true,j_marble=true,j_certificate=true}
    function R.supports(key,secondary)
        local c=G.P_CENTERS[key]
        if not c then return false,'Comodin no disponible: '..tostring(key) end
        if c.jfus_no_ability_fusion or blocked[key] or key:match('^j_poke_') then
            return false,'Habilidad especial no compatible: '..tostring(key)
        end
        if secondary and (type(c.add_to_deck)=='function' or type(c.remove_from_deck)=='function' or type(c.update)=='function' or type(c.set_ability)=='function') then
            return false,'Habilidad con efectos de inventario/evolucion: '..tostring(key)
        end
        return true
    end
    local function proxy_for(host,part)
        local map=proxies[host]; if not map then map=setmetatable({},{__mode='k'}); proxies[host]=map end
        local p=map[part]
        local c=G.P_CENTERS[part.key]; if not c then return nil end
        if not p then
            p=setmetatable({jfus_virtual=true},{__index=function(_,k) return host[k] end})
            -- Visual calls use the real card. Never insert the proxy or destroy
            -- the real card through a component's lifecycle functions.
            p.juice_up=function(_,...) if host.juice_up then return host:juice_up(...) end end
            p.start_dissolve=function() part.disabled=true end
            p.shatter=p.start_dissolve; p.remove=p.start_dissolve
            p.set_ability=function() error('Cambio de identidad de habilidad no soportado') end
            p.add_to_deck=function() error('Alta virtual no soportada') end
            p.remove_from_deck=function() error('Baja virtual no soportada') end
            p.set_edition=function() error('Edicion virtual no soportada') end
            p.set_seal=function() error('Sello virtual no soportado') end
            p.set_cost=function() end
            map[part]=p
        end
        p.ability=part.ability; p.config={center=c,center_key=part.key,card=host.config and host.config.card}
        p.edition=false; p.seal=false; p.area=host.area; p.debuff=host.debuff
        p.added_to_deck=host.added_to_deck; p.jfus_parts=false
        return p
    end
    local function run(host,part,fn,context)
        if part.disabled or failed[part] then return end
        local p=proxy_for(host,part); if not p then return end
        local ctx={}; for k,v in pairs(context or {}) do ctx[k]=v end
        if ctx.other_card==host then ctx.other_card=p end
        local ok,ret,triggered=pcall(fn,p,ctx)
        part.ability=p.ability
        if not ok then
            failed[part]=true; part.disabled=true
            log_error('Habilidad desactivada ('..part.key..'): '..tostring(ret))
            if type(card_eval_status_text)=='function' then pcall(card_eval_status_text,host,'extra',nil,nil,nil,{message='Habilidad incompatible',colour=G.C.RED}) end
            return
        end
        -- Rewrite virtual card references in the effect chain for animations.
        local function remap(e,seen)
            if type(e)~='table' or seen[e] then return end; seen[e]=true
            for k,v in pairs(e) do if v==p then e[k]=host end end
            remap(e.extra,seen)
        end
        if type(ret)=='table' then remap(ret,{}) end
        return ret,triggered
    end
    local prev_calc=Card.calculate_joker
    Card.calculate_joker=function(self,context,...)
        if self.jfus_virtual or not self.jfus_parts or #self.jfus_parts==0 or self.debuff or self.jfus_preview or running[self] then
            return prev_calc(self,context,...)
        end
        -- Don't evaluate reserve snapshots or shop previews as active abilities.
        if self.area~=G.jokers then return prev_calc(self,context,...) end
        running[self]=true
        local args={...}; local n=select('#',...); local unpacker=unpack or table.unpack
        local ok,result,triggered=xpcall(function()
            local base,flag=prev_calc(self,context,unpacker(args,1,n))
            local effects={}; if base then effects[#effects+1]=base end
            for _,part in ipairs(self.jfus_parts) do
                local c=G.P_CENTERS[part.key]
                if c and (not context.blueprint or c.blueprint_compat) then
                    local e,t=run(self,part,prev_calc,context)
                    if e then effects[#effects+1]=e end; flag=flag or t
                end
            end
            return A.merge(effects),flag
        end,debug.traceback)
        running[self]=nil
        if not ok then error(result) end
        return result,triggered
    end
    local prev_bonus=Card.calculate_dollar_bonus
    if type(prev_bonus)=='function' then
        Card.calculate_dollar_bonus=function(self,...)
            local base=prev_bonus(self,...)
            if self.jfus_virtual or self.debuff or self.area~=G.jokers or not self.jfus_parts then return base end
            local total=base; local args={...}; local n=select('#',...); local unpacker=unpack or table.unpack
            for _,part in ipairs(self.jfus_parts) do
                local x=run(self,part,function(p) return prev_bonus(p,unpacker(args,1,n)) end,{})
                if x then total=(total or 0)+x end
            end
            return total
        end
    end
    local prev_save=Card.save
    Card.save=function(self,...)
        local data=prev_save(self,...)
        if self.jfus_parts and #self.jfus_parts>0 then data.jfus_parts=clone(self.jfus_parts) end
        return data
    end
    local prev_load=Card.load
    Card.load=function(self,data,...)
        local r=prev_load(self,data,...)
        self.jfus_parts=data.jfus_parts and clone(data.jfus_parts) or nil
        return r
    end
    -- Copying a card should preserve its inherited abilities, where the engine
    -- uses the standard copy_card helper.
    local prev_copy=copy_card
    if type(prev_copy)=='function' then
        copy_card=function(card,...)
            local result=prev_copy(card,...)
            if result and card.jfus_parts then result.jfus_parts=clone(card.jfus_parts) end
            return result
        end
    end
    function R.parts(item)
        return (item.jfus_stored and item.data.jfus_parts or item.jfus_parts) or {}
    end
    function R.is_fused(item)
        if not item then return false end
        local data=item.jfus_stored and item.data or item
        return data and (data.jfus_pair_art~=nil and data.jfus_pair_art~=false or #R.parts(item)>0) or false
    end
    function R.key(item)
        return item.jfus_stored and item.key or item.config.center.key
    end
    function R.ability(item)
        return item.jfus_stored and item.data.ability or item.ability
    end
    function R.name(key)
        local c=G.P_CENTERS[key]; if not c then return key end
        if type(localize)=='function' then
            local ok,n=pcall(localize,{type='name_text',set='Joker',key=key})
            if ok and type(n)=='string' and n~='ERROR' then return n end
        end
        return c.name or key
    end
    function R.info(item)
        local out={R.name(R.key(item))}
        for _,p in ipairs(R.parts(item)) do out[#out+1]=R.name(p.key)..(p.disabled and ' [inactiva]' or '') end
        return out
    end
    if type(Card.generate_UIBox_ability_table)=='function' then
        local prev_ui=Card.generate_UIBox_ability_table
        Card.generate_UIBox_ability_table=function(self,...)
            local ui=prev_ui(self,...)
            if type(ui)=='table' and type(ui.main)=='table' and not self.jfus_virtual and self.jfus_parts and #self.jfus_parts>0 then
                local function line(s)
                    return {{n=G.UIT.T,config={text=s,scale=0.3,colour=G.C.UI.TEXT_DARK}}}
                end
                local function heading(n,key,disabled)
                    return line('Habilidad '..n..': '..R.name(key)..(disabled and ' (inactiva)' or ''))
                end
                -- Retain the native rows (colours, dynamic loc_vars, and multi-box data).
                -- The inherited component has its own center and saved ability;
                -- never generate its text using the carrier's counters.
                local args={...}; local n=select('#',...); local unpacker=unpack or table.unpack
                local main=ui.main
                table.insert(main,1,heading(1,R.key(self)))
                table.insert(main,1,line(A.count(self.jfus_parts)..' habilidades'))
                for i,part in ipairs(self.jfus_parts) do
                    local c=G.P_CENTERS[part.key]
                    main[#main+1]=line(' ')
                    main[#main+1]=heading(i+1,part.key,part.disabled)
                    local secondary
                    if c then
                        local p=setmetatable({jfus_virtual=true,jfus_parts=false,jfus_pair_art=false,
                            ability=clone(part.ability),config={center=c,center_key=part.key,card=self.config.card},
                            params=clone(self.params or {}),edition=false,seal=false,pinned=false,
                            debuff=self.debuff,ability_UIBox_table=false},{__index=self})
                        local ok,result=pcall(function()return prev_ui(p,unpacker(args,1,n))end)
                        if ok and type(result)=='table' and type(result.main)=='table' then secondary=result end
                    end
                    if secondary and #secondary.main>0 then
                        for _,r in ipairs(secondary.main) do main[#main+1]=r end
                        if type(secondary.info)=='table' then
                            ui.info=ui.info or {}
                            for _,r in ipairs(secondary.info) do ui.info[#ui.info+1]=r end
                        end
                    else
                        main[#main+1]=line('Descripcion no disponible')
                    end
                end
            end
            return ui
        end
    end
    return R
end
