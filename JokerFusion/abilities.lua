-- Fusion state and cost. One original Joker = one ability component.
local M={}
function M.count(parts) return 1+#(parts or {}) end
function M.price(a,b)
    return 5*((a>1 and a or 0)+(b>1 and b or 0))
end
function M.join(a,b,copy)
    local out={}
    for _,p in ipairs(a or {}) do out[#out+1]=copy(p) end
    for _,p in ipairs(b or {}) do out[#out+1]=copy(p) end
    return out
end
-- Nested extra is the SMODS effect chain: preserve order, don't add/multiply
-- returned fields manually (different effects need different operations).
function M.merge(effects)
    local first,last
    for _,effect in ipairs(effects) do
        if effect==true then effect={remove=true} end
        if type(effect)=='table' and next(effect) then
            local head,tail
            local seen={}
            while type(effect)=='table' and not seen[effect] do
                seen[effect]=true
                local e={}; for k,v in pairs(effect) do if k~='extra' then e[k]=v end end
                if tail then tail.extra=e else head=e end; tail=e
                effect=effect.extra
            end
            if last then last.extra=head else first=head end; last=tail
        end
    end
    return first
end
return M
