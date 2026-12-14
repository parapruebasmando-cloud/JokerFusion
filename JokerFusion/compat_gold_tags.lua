-- All in Jest 0.7.4: its gold-tag upgrade scan assumes every tag has config.
-- Scope the compatibility to the exact helper, not to all tag creation or rerolls.
local M={}
local installed=setmetatable({},{__mode='k'})
local function pack(...) return {n=select('#',...),...} end
local unpack_values=table.unpack or unpack
local function source_matches(info)
    return info and type(info.source)=='string' and info.source:find('Utils/utility_functions/functions.lua',1,true)~=nil
end
function M.install(smods, log)
    local aij=smods and smods.Mods and smods.Mods.allinjest
    if not aij or aij.version~='0.7.4' or not smods.Mods.Cryptid then return false end
    local reroll=rawget(_G,'aij_reroll_tags')
    if type(reroll)~='function' then return false end
    if installed[reroll] then return true end
    if not (debug and debug.getupvalue and debug.setupvalue and debug.getinfo and debug.getlocal) then return false end
    if not source_matches(debug.getinfo(reroll,'S')) then return false end
    for i=1,100 do
        local name,original=debug.getupvalue(reroll,i)
        if not name then break end
        if name=='get_next_reroll_tag_key' and type(original)=='function' and source_matches(debug.getinfo(original,'S')) then
            local warned=false
            local function protected(args,current,...)
                local tags=G and G.P_TAGS
                if type(args)~='table' or not args.do_not_change_tags or not args.force_gold or type(tags)~='table' then
                    return original(args,current,...)
                end
                local extra=pack(...)
                local patched={}
                -- A missing config is equivalent to no registered gold upgrade.
                -- Restore the original definitions even when the scan errors.
                for key,tag in pairs(tags) do
                    if type(key)=='string' and key:sub(1,8)=='tag_cry_' and type(tag)=='table' and tag.config==nil then
                        local config={}
                        patched[#patched+1]={tag=tag,config=config}
                        tag.config=config
                    end
                end
                local recover=false
                local function on_error(err)
                    -- Only the reported crash, for a valid Cryptid tag without a resolved upgrade.
                    if type(err)=='string' and err:find('attempt to index',1,true) and err:find('nil value',1,true)
                        and type(current)=='string' and current:sub(1,8)=='tag_cry_' and type(tags[current])=='table' then
                        for level=2,40 do
                            local info=debug.getinfo(level,'flS')
                            if not info then break end
                            if info.func==original and info.currentline==1622 and source_matches(info) then
                                local saw=false;local upgraded;local actual;local actual_args
                                for j=1,100 do
                                    local k,v=debug.getlocal(level,j)
                                    if not k then break end
                                    if k=='upgraded_tag_key' then saw=true;upgraded=v end
                                    if k=='current_tag' then actual=v end
                                    if k=='args' then actual_args=v end
                                end
                                recover=saw and upgraded==nil and actual==current and actual_args==args
                                break
                            end
                        end
                    end
                    return err
                end
                local result=pack(xpcall(function() return original(args,current,unpack_values(extra,1,extra.n)) end,on_error))
                for _,entry in ipairs(patched) do
                    if entry.tag.config==entry.config then entry.tag.config=nil end
                end
                if result[1] then return unpack_values(result,2,result.n) end
                if not recover then error(result[2],0) end
                -- No verified gold upgrade: keep this tag rather than losing it or
                -- aborting the outer loop, which still processes the remaining blinds.
                if not warned then
                    warned=true
                    if type(log)=='function' then pcall(log,'All in Jest 0.7.4: no se pudo dorar una etiqueta de Cryptid; se conserva la original.') end
                end
                return current
            end
            debug.setupvalue(reroll,i,protected)
            installed[reroll]=true
            return true
        end
    end
    return false
end
return M
