-- Capacity projection without executing a card's add/remove hooks.
local M={}
local function num(v)return type(v)=='number' and v==v and math.abs(v)<1e9 and v or 0 end
function M.slot_delta(card,modern)
 local a=card.ability or {};local e=card.edition or {}
 local grant=a.card_limit
 if type(grant)~='number' then grant=e.card_limit or (e.negative and 1 or 0) end
 return num(grant)-(modern and num(a.extra_slots_used or e.extra_slots_used) or 0)
end
function M.limit(area)
 if area.handle_card_limit then area:handle_card_limit() end
 return num(area.config.card_limit)
end
function M.can_remove(area,card,passive)
 local limit=M.limit(area);local remaining=#area.cards-1
 local after=limit-(area.config.fixed_limit and 0 or M.slot_delta(card,area.config.card_limits~=nil))-num(passive)
 if remaining>after then return false,'No se puede mover: hay espacios de comodin ocupados.' end
 return true
end
function M.can_add(area,card,passive)
 local limit=M.limit(area);local after=limit+(area.config.fixed_limit and 0 or M.slot_delta(card,area.config.card_limits~=nil))+num(passive)
 if #area.cards+1>after then return false,'No hay espacio de comodines.' end
 return true
end
function M.inside(t,p)
 return t and p and type(p.x)=='number' and type(p.y)=='number' and p.x>=t.x and p.x<=t.x+t.w and p.y>=t.y and p.y<=t.y+t.h
end
return M
