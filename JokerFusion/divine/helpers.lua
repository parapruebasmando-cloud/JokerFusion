local H={}
-- Balatro's Object:extend() classes (Event, Tag, Card) are callable tables.
function H.callable(v)
 if type(v)=='function' then return true end
 local mt=(type(v)=='table' or type(v)=='userdata') and getmetatable(v)
 return type(mt)=='table' and type(mt.__call)=='function'
end
function H.added_tag(c)
 if type(c.tag_added)=='table' then return c.tag_added end
 if c.tag_added and type(c.tag)=='table' then return c.tag end
end
function H.rank(c) return c and c.get_id and c:get_id() end
function H.face(c) return c and c.is_face and c:is_face(true) end
function H.faces(cards) local n=0; for _,v in ipairs(cards or {}) do if H.face(v) then n=n+1 end end; return n end
function H.royal(c) local n=H.rank(c); return n==12 or n==13 end
function H.removed(c) return c.remove_playing_cards and not c.blueprint end
function H.played(c) return c.individual and c.cardarea==G.play and not c.repetition and not c.blueprint and c.other_card and not c.other_card.debuff end
function H.discard(c) return c.discard and not c.blueprint and not c.repetition and c.other_card end
function H.round_end(c) return c.end_of_round and not c.individual and not c.repetition and not c.blueprint and not c.game_over end
function H.times(x,m,n) if type(to_big)=='function' then return to_big(x)*to_big(m)^n end; return math.min(1e300,x*m^n) end
function H.boss_key() local b=G.GAME and G.GAME.blind; return b and b.boss and b.config and b.config.blind and b.config.blind.key end
function H.disable_boss(card,c)
 local b=G.GAME and G.GAME.blind
 if b and (b.boss or (c.blind and c.blind.boss)) and not b.disabled and b.disable then b:disable(); return true end
 return false
end
function H.consumable_key(c) local v=c and c.config and c.config.center; if v and v.consumeable and v.key then return v.key end end
function H.is_planet(c) return c and c.config and c.config.center and (c.config.center.set=='Planet' or c.ability and c.ability.set=='Planet') end
function H.random(k) return pseudorandom(pseudoseed('jfus_divine_'..k)) end
local function choose(keys,k) if #keys==0 then return end; table.sort(keys); return keys[math.min(#keys,math.floor(H.random(k)*#keys)+1)] end
function H.spawn_consumable(card,key)
 local center=key and G.P_CENTERS[key]; if not center or not center.consumeable then return false end
 if H.queue_negative_consumable then return H.queue_negative_consumable(center.set,key) end
 if not G.consumeables then return false end
 local game=G.GAME
 G.E_MANAGER:add_event(Event({trigger='after',delay=0,func=function()
  if G.GAME~=game or not G.consumeables then return true end
  local new=SMODS.create_card{set=center.set,key=key,area=G.consumeables,no_edition=true,skip_materialize=true}
  if new then new:set_edition({negative=true},true,true); new:add_to_deck(); G.consumeables:emplace(new) end
  return true
 end})); return true
end
local function owned_keys() local keys,seen={},{}; for _,c in ipairs(G.consumeables and G.consumeables.cards or {}) do local k=H.consumable_key(c); if k and not seen[k] then seen[k]=true; keys[#keys+1]=k end end; return keys end
function H.copy_consumable(card)
 local keys=owned_keys(); if #keys==0 then for _,c in ipairs(G.P_CENTER_POOLS.Tarot or {}) do if c.key and not c.hidden then keys[#keys+1]=c.key end end end
 local k=choose(keys,'copy'); if k then H.spawn_consumable(card,k) end
end
function H.copy_each(card) for _,k in ipairs(owned_keys()) do H.spawn_consumable(card,k) end end
function H.other_planet(card,key)
 local keys={}; for _,c in ipairs(G.P_CENTER_POOLS.Planet or {}) do if c.key~=key and not c.hidden then keys[#keys+1]=c.key end end
 local k=choose(keys,'planet'); if k then H.spawn_consumable(card,k) end
end
function H.level_planet(c,n)
 local hand=c.ability and c.ability.consumeable and c.ability.consumeable.hand_type or c.ability and c.ability.hand_type
 if not hand then local center=c.config and c.config.center; hand=center and center.config and center.config.hand_type end
 if hand and G.GAME.hands[hand] and type(level_up_hand)=='function' then level_up_hand(c,hand,true,n); return true end
 return false
end
function H.buff_rank(rank,amount)
 local n=0
 for _,v in ipairs(G.playing_cards or {}) do if H.rank(v)==rank and v.ability and not v.getting_sliced and not v.removed then v.ability.perma_x_mult=(v.ability.perma_x_mult or 0)+amount; n=n+1 end end
 return n
end
return H
