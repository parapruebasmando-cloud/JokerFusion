-- API 4: shared boss protections, round tracking, safe optional actions and tag copies.
return function(H,E)
 local A={}
 function H.boss() local b=G and G.GAME and G.GAME.blind; return b and b.boss and b or nil end
 function H.boss_win(c) return H.round_end(c) and not c.retrigger_joker and (c.beat_boss==true or (c.beat_boss==nil and H.boss()~=nil)) end
 function H.clean_event(c) return not c.blueprint and not c.retrigger_joker and not c.repetition end
 -- Same event detector as the approved Borranglevent; exclude synthetic discard replay.
 function H.borra_event(c) return not c.jfus_rw_discard_replay and H.clean_event(c)and(H.played(c)or (c.setting_ability and not c.unchanged)or c.press_play or c.ante_change or c.joker_type_destroyed or c.card_added or c.playing_card_added or c.tag_triggered or c.tag_added or c.skip_blind or c.poker_hand_changed or c.reroll_shop or c.using_consumeable or c.selling_card or c.buying_card or c.ending_booster or c.open_booster or c.skipping_booster or c.ending_shop or c.starting_shop or c.blind_defeated or c.discard or c.setting_blind or (c.destroy_card and c.cardarea==G.play)) end
 function H.boss_action_ready() local b=H.boss(); if not b then return false end; local r=G.GAME.current_round or {}; return b and not b.disabled and G.STATES and G.STATE==G.STATES.SELECTING_HAND and (r.hands_played or 0)==0 and G.GAME.facing_blind~=false end
 function H.adjacent(card) local out={}; local cards=G.jokers and G.jokers.cards or {}; for i,v in ipairs(cards) do if v==card then if cards[i-1] then out[#out+1]=cards[i-1] end; if cards[i+1] then out[#out+1]=cards[i+1] end; break end end; return out end
 function H.copy_neighbors(card,c,n)
  if not SMODS.blueprint_effect then return end
  local effects={}; for _,v in ipairs(H.adjacent(card)) do if H.copy_allowed(v) then for i=1,n do local ctx={}; for k,x in pairs(c) do ctx[k]=x end; local effect=SMODS.blueprint_effect(card,v,ctx); if effect then effects[#effects+1]=effect end end end end
  local root,tail; local seen={}; for _,v in ipairs(effects) do if not seen[v] then if not root then root=v else tail.extra=v end; tail=v; seen[v]=true; while type(tail.extra)=='table' and not seen[tail.extra] do tail=tail.extra; seen[tail]=true end; if type(tail.extra)=='table' then tail.extra=nil end end end; return root
 end
 function H.protect_permanently(v) if v and v.ability then v.ability.jfus_boss_immune=true; if SMODS.recalc_debuff then H.defer(function() if H.live(v) then SMODS.recalc_debuff(v) end end) end end end
 function H.is_negative(v) return v and v.edition and (v.edition.negative or v.edition.key=='e_negative') end
 function H.is_playing(v) if v and SMODS.is_playing_card then return not not SMODS.is_playing_card(v) end; for _,p in ipairs(G.playing_cards or {}) do if p==v then return true end end; return false end
 function H.empty_slots() return math.max(0,(G.jokers.config.card_limit or 0)-#G.jokers.cards) end
 function H.round_epoch() return G.GAME.jfus_round_epoch or 0 end
 function H.was_drawn(v)
  if not v then return false end
  local epoch=H.round_epoch();local tracked=G.GAME.jfus_drawn_cards
  return (v.ability and v.ability.jfus_draw_epoch==epoch) or (v.playing_card~=nil and tracked and tracked[tostring(v.playing_card)]==epoch) or false
 end
 local function mark_drawn(v)
  if not v then return end
  local epoch=H.round_epoch();if epoch<=0 then return end
  if v.ability then v.ability.jfus_draw_epoch=epoch end
  -- Independent saved IDs survive enhancements that replace ability tables.
  if v.playing_card~=nil then local t=G.GAME.jfus_drawn_cards or {};G.GAME.jfus_drawn_cards=t;t[tostring(v.playing_card)]=epoch end
 end
 function H.stayed_held(v) return v and v.ability and v.ability.jfus_first_held==H.round_epoch() and v.ability.jfus_left_epoch~=H.round_epoch() end
 function H.duplicate_tag(c,n)
  local tag=H.added_tag(c); if type(tag)~='table' or not tag.key or tag.key=='tag_double' or tag.jfus_victoria_copy or tag.jfus_tag_copy or not H.clean_event(c) or not G.P_TAGS or not G.P_TAGS[tag.key] or not H.callable(Tag) or type(add_tag)~='function' then return false end
  local key=tag.key; return H.defer(function() for i=1,n do local t=Tag(key); t.jfus_tag_copy=true; t.jfus_victoria_copy=true; add_tag(t) end end)
 end
 function H.can_sacrifice_consumable(v)
  return H.live(v) and v.area==G.consumeables and H.consumable_key(v) and not v.jfus_destroy_pending and not (v.ability and v.ability.eternal) and not (SMODS.is_eternal and SMODS.is_eternal(v,{destroying_cards=true})) and type(SMODS.destroy_cards)=='function'
 end
 function H.sacrifice_consumable(v)
  if not H.can_sacrifice_consumable(v) then return false end
  local ok,err=pcall(SMODS.destroy_cards,{v},false,true); if not ok then if E.log then E.log(err) end; return false end
  -- Native destruction normally marks the card as sliced/dissolving or removes it synchronously.
  -- Do not grant a benefit when a protection or another mod leaves it untouched.
  return v.removed or v.getting_sliced or (v.dissolve and v.dissolve>0) or v.area~=G.consumeables
 end
 function A.protect(D,v)
  local b=H.boss(); if not b or b.disabled or not H.live(v) then return false end
  if v.ability and v.ability.jfus_boss_immune then return true end
  for _,j in ipairs(G.jokers and G.jokers.cards or {}) do local center=H.center(j); local d=center and D.by_key[center.key]; if d and d.protect and (H.active(j) or (j==v and d.self_protect and H.live(j) and j.added_to_deck~=false)) then
   local ok,r=pcall(d.protect,j.ability.extra,j,v); if ok and r then return true elseif not ok and E.log then E.log(r) end
  end end; return false
 end
 function A.observe(D)
  if not (G and G.GAME and G.jokers and H.boss()) then return end
  for _,j in ipairs(G.jokers.cards or {}) do local center=H.center(j); local d=center and D.by_key[center.key]; if d and d.observe and H.active(j) then local ok,err=pcall(d.observe,j.ability.extra,j); if not ok and E.log then E.log(err) end end end
 end
 function A.context(D,c)
  if not (G and G.GAME) or not H.clean_event(c) then return end
  if c.setting_blind then G.GAME.jfus_round_epoch=H.round_epoch()+1;G.GAME.jfus_drawn_cards={}; if G.GAME.jfus_permanent_boss_factor then H.scale_boss(G.GAME.jfus_permanent_boss_factor) end end
  if (c.hand_drawn or c.first_hand_drawn) and H.round_epoch()>0 then
   for _,v in ipairs(G.hand and G.hand.cards or {}) do mark_drawn(v) end
   for _,v in ipairs(type(c.hand_drawn)=='table' and c.hand_drawn or {}) do mark_drawn(v) end
   if c.first_hand_drawn then for _,v in ipairs(G.hand and G.hand.cards or {}) do if v.ability then v.ability.jfus_first_held=H.round_epoch(); v.ability.jfus_left_epoch=nil; v.ability.jfus_draw_epoch=H.round_epoch() end end end
  end
  if (c.before or c.pre_discard) and H.round_epoch()>0 then for _,v in ipairs(c.full_hand or {}) do mark_drawn(v);if v.ability then v.ability.jfus_left_epoch=H.round_epoch() end end end
  if c.debuff_card and A.protect(D,c.debuff_card) then return {prevent_debuff=true} end
 end
 -- Available actions are revalidated at click time. No references are persisted in saves.
 function A.actions(D)
  local out={}; local boss_ready=H.boss_action_ready()
  for _,j in ipairs(G.jokers and G.jokers.cards or {}) do local center=H.center(j); local d=center and D.by_key[center.key]; if d and d.actions and (boss_ready or d.anytime_actions) and H.active(j) then for _,a in ipairs(d.actions(j.ability.extra,j) or {}) do a.owner=j; a.definition=d; out[#out+1]=a end end end; return out
 end
 function A.execute(D,action)
  if not action then return false,'Accion no disponible' end
  for _,a in ipairs(A.actions(D)) do if a.owner==action.owner and a.id==action.id and a.target==action.target and a.target2==action.target2 then local ok,r,msg=pcall(a.run); if not ok then if E.log then E.log(r) end; return false,'No se pudo completar' end; return r,msg end end
  return false,'Accion no disponible'
 end
 function A.install(D)
  if not (Game and Game.update) then return end
  local update=Game.update; Game.update=function(self,dt,...) local r=update(self,dt,...); if G and G.STAGES and G.STAGE==G.STAGES.RUN then A.observe(D) end; return r end
  if CardArea then for _,key in ipairs({'emplace','remove_card','change_size'}) do local orig=CardArea[key];local action=key; if orig then CardArea[key]=function(self,...) local r=orig(self,...); if G and self==G.jokers then
     A.observe(D)
     -- Observe Wamba collections at the moment a card enters the active area.
     -- No preview, reserve removal or shop display is an acquisition.
     if action=='emplace' and G.GAME then for _,j in ipairs(H.cards(G.jokers))do
      local center=H.center(j);local d=center and D.by_key[center.key]
      if d and d.observe_acquisitions and d.update and H.active(j) and j.ability and j.ability.extra then
       local ok,err=pcall(d.update,j.ability.extra,j);if not ok and E.log then E.log(err)end
      end
     end end
    end; return r end end end end
 end
 return A
end
