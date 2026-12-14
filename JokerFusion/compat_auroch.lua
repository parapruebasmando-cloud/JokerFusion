-- All in Jest 0.7.4: the Auroch round reset can index a missing rank.
-- Do not replace the deck, reroll a boss, or skip reset_game_globals.
-- Only recover the precise observed empty-rank failure in this upvalue.
local M = {}
local installed = setmetatable({}, {__mode='k'})
local function pack(...) return {n=select('#',...), ...} end
local unpack_values = table.unpack or unpack
local function known_source(info)
    return type(info.source)=='string' and info.source:find('smods_mod_scope_functions.lua',1,true) ~= nil
end
function M.install(smods, log)
    local aij=smods and smods.Mods and smods.Mods.allinjest
    if not aij or aij.version~='0.7.4' then return false end
    local reset=aij.reset_game_globals
    if type(reset)~='function' then return false end
    if installed[reset] then return true end
    if not (debug and debug.getupvalue and debug.setupvalue and debug.getinfo and debug.getlocal) then return false end
    for i=1,100 do
        local name,original=debug.getupvalue(reset,i)
        if not name then break end
        if name=='reset_the_auroch_blind' and type(original)=='function' and known_source(debug.getinfo(original,'S')) then
            local warned=false
            local function protected(...)
                local args=pack(...)
                local recover=false
                local function on_error(err)
                    if type(err)=='string' and err:find('attempt to index',1,true) and err:find('nil value',1,true) then
                        for level=2,40 do
                            local info=debug.getinfo(level,'flS')
                            if not info then break end
                            if info.func==original and info.currentline==93 and known_source(info) then
                                local saw_rank,rank,rank_table=false,nil,nil
                                for j=1,100 do
                                    local key,value=debug.getlocal(level,j)
                                    if not key then break end
                                    if key=='common_rank' then saw_rank=true;rank=value end
                                    if key=='rank_table' then rank_table=value end
                                end
                                recover=saw_rank and rank==nil and type(rank_table)=='table' and next(rank_table)==nil
                                break
                            end
                        end
                    end
                    return err
                end
                local result=pack(xpcall(function()return original(unpack_values(args,1,args.n))end,on_error))
                if result[1] then return unpack_values(result,2,result.n) end
                if not recover then error(result[2],0) end
                -- Leave existing rank state alone. Remaining round resets still run.
                if not warned then
                    warned=true
                    if type(log)=='function' then pcall(log,'All in Jest 0.7.4: Auroch sin rango valido; se conserva el estado anterior.') end
                end
            end
            debug.setupvalue(reset,i,protected)
            installed[reset]=true
            return true
        end
    end
    return false
end
return M
