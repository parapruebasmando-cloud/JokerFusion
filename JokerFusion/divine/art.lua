-- Reuse ingredient atlas layers; optional runtime diagonal composition.
return function(D,log,cfg,load_split,settings)
 cfg=cfg or {}
 local cards=setmetatable({},{__mode="k"})
 local samples=setmetatable({},{__mode="k"})
 local owners=setmetatable({},{__mode="kv"})
 local A={}
 if SMODS and SMODS.Atlas then SMODS.Atlas{key='divine_empty',path='divine_empty.png',px=71,py=95} end
 local function recipe(card)
  if card and card.jfus_pair_art and card.jfus_pair_art.a and card.jfus_pair_art.b then
   return {a=card.jfus_pair_art.a,b=card.jfus_pair_art.b,key='jfus_pair_art'}
  end
  return card and card.config and card.config.center and D.by_key[card.config.center.key]
 end
 local function orientation(d)
  local a,b=d.a,d.b;if b<a then a,b=b,a end
  local h=0;for i=1,#a+#b do h=(h*33+(a..b):byte(i))%2147483647 end
  if h%2==1 then return b,a end;return a,b
 end
 A.orientation=orientation
 local function atlas(c,soul)
  local high=G.SETTINGS and G.SETTINGS.colourblind_option
  local prefix=high and 'hc_' or 'lc_'
  local k=soul and (c[prefix..'soul_atlas'] or c.soul_atlas) or nil
  k=k or c[prefix..'atlas'] or c.atlas or 'Joker'
  return G.ASSET_ATLAS and G.ASSET_ATLAS[k]
 end
 local function valid(p)return type(p)=='table' and type(p.x)=='number' and type(p.y)=='number'end
 local function assign(sprite,a,p)
  if not(sprite and type(sprite.set_sprite_pos)=='function' and a and valid(p))then return false end
  sprite.atlas=a
  if sprite.scale and a.px and a.py then
   sprite.scale.x=a.px;sprite.scale.y=a.py
   if sprite.T and sprite.T.w and sprite.T.h and sprite.T.w>0 and sprite.T.h>0 then sprite.scale_mag=math.min(a.px/sprite.T.w,a.py/sprite.T.h)end
  end
  sprite:set_sprite_pos({x=p.x,y=p.y});return true
 end
 local split=load_split and load_split()(atlas,valid,log,settings)
 local saved=settings or {}
 local sample_split,sample_signature
 local function draft_values(draft)
  local out,parts={},{}
  for k,v in pairs(saved)do
   local n=tonumber(draft[k])
   if n and n==n and n~=math.huge and n~=-math.huge then out[k]=n else out[k]=v end
   if k:find('fluid_',1,true)==1 or k:find('mix_',1,true)==1 or k:find('angle_',1,true)==1 or k:find('position_',1,true)==1 or k:find('width_',1,true)==1 or k:find('wave_',1,true)==1 or k:find('brush_',1,true)==1 or k:find('tear_',1,true)==1 then
    parts[#parts+1]=k..'='..tostring(out[k])
   end
  end
  table.sort(parts);return out,table.concat(parts,'|')
 end
 local function compositor(card)
  local draft=card.jfus_shader_draft
  if not draft or not split then return split end
  local values,sig=draft_values(draft);local _,saved_sig=draft_values(saved)
  if sig==saved_sig then return split end
  if not sample_split then sample_split=load_split()(atlas,valid,log,values);sample_signature=sig
  elseif sample_signature~=sig then sample_split.configure(values);sample_signature=sig end
  return sample_split
 end
 local function layer(sprite,c,soul)
  local p=soul and c.soul_pos or c.pos;local a=atlas(c,soul)
  return assign(sprite,a,p)
 end
 local function draw(card)
  local d=recipe(card);if not d or not G.P_CENTERS or not card.children then return end
  local f,b=orientation(d);local face,bg=G.P_CENTERS[f],G.P_CENTERS[b]
  if not(face and bg)then return end
  cards[card]=true
  if card.children.center then owners[card.children.center]=card end
  if card.children.floating_sprite then owners[card.children.floating_sprite]=card end
  local empty=G.ASSET_ATLAS and G.ASSET_ATLAS.jfus_divine_empty
  local active_split=compositor(card)
  -- Normal Jokers have only a center sprite. The shader already supports
  -- compositing complete (flattened) images in mode 0: do not require a soul
  -- sprite on the carrier. When it exists, keep the native floating layer.
  local floating_sprite=card.children.floating_sprite
  local can_float=floating_sprite and type(floating_sprite.set_sprite_pos)=='function'
  if cfg.split_art and active_split and (f~=b or card.jfus_pair_art) and card.children.center and (not floating_sprite or (can_float and empty)) then
   local ok,merged,floating=pcall(active_split.get,face,bg,cfg.torn_art~=false,not not (can_float and cfg.floating_art==true),cfg.mixed_art==true,cfg.fluid_art==true,card.jfus_pull)
   if ok and merged then
    if (not floating_sprite or assign(floating_sprite,floating or empty,{x=0,y=0})) and assign(card.children.center,merged,{x=0,y=0})then
     card.jfus_art=f;card.jfus_art_style='split';return
    end
   elseif not ok and not card.jfus_split_error then card.jfus_split_error=true;log('Arte diagonal: '..tostring(merged)) end
  end
  -- Never leave a stale generated texture if the selected mode cannot be used.
  local center=card.children.center
  if center and center.atlas and center.atlas.jfus_split then layer(center,card.config.center,false) end
  card.jfus_art_style='layers' 
  -- Both sources must actually have separable layers; a flattened image
  -- cannot be used as a clean background. Keep a complete source otherwise.
  if not(valid(face.soul_pos) and valid(bg.soul_pos))then
   if valid(bg.soul_pos) and valid(face.pos) then face,bg=bg,face end
   -- Use a complete layered ingredient where possible; otherwise show a
   -- complete flattened ingredient, with a transparent floating layer.
   if valid(face.soul_pos) then bg=face else
    -- A transparent shared sprite keeps Balatro's floating draw path intact.
    local empty=G.ASSET_ATLAS and G.ASSET_ATLAS.jfus_divine_empty
    local floating=card.children.floating_sprite
    if empty and floating and type(floating.set_sprite_pos)=='function' and layer(card.children.center,face,false) then
     assign(floating,empty,{x=0,y=0});card.jfus_art=f
    end
    return
   end
  end
  if not (atlas(bg,false) and atlas(face,true) and valid(bg.pos) and card.children.center and card.children.floating_sprite) then return end
  layer(card.children.center,bg,false);layer(card.children.floating_sprite,face,true)
  card.jfus_art=f
 end
 local function safe(card)
  local ok,err=pcall(draw,card);if not ok and not card.jfus_art_error then card.jfus_art_error=true;log('Arte divino: '..tostring(err))end
 end
 local original=Card.set_sprites
 if type(original)=='function' then Card.set_sprites=function(self,center,front,...)
  local r=original(self,center,front,...);if center and recipe(self) then safe(self)end;return r
 end end
 function A.apply(card,key) if recipe(card) then safe(card)end end
 function A.apply_pair(card,a,b) if not card then return end; card.jfus_pair_art={a=a,b=b}; safe(card) end
 -- The preview shares the compositor implementation, not the live cache.
 -- GPU rendering is scheduled from update, never Card:draw.
 local function refresh_sample(card)
  safe(card)
  local draft=card.jfus_shader_draft
  local base=card.children and card.children.center and card.children.center.atlas
  local wanted=cfg.fluid_art and 'fluid' or cfg.mixed_art==true and 'mixed' or cfg.torn_art~=false and 'torn' or 'gold'
  local ok=not cfg.split_art or (card.jfus_art_style=='split' and base and base.jfus_split_mode==wanted)
  if card.states then card.states.visible=not not ok end
  if draft then
   local _,sig=draft_values(draft);local _,saved_sig=draft_values(saved)
   card.jfus_preview_signature=sig
   draft.preview_message=not cfg.split_art and 'Arte combinado desactivado' or ok and (sig==saved_sig and 'Ajustes guardados' or 'Vista previa sin guardar') or 'Vista previa no disponible'
  end
 end
 function A.refresh()
  for card in pairs(cards)do
   if not card.removed then
    if card.jfus_shader_sample then refresh_sample(card) else safe(card) end
   end
  end
 end
 function A.configure(values)
  saved=values or {};if split and split.configure then split.configure(saved)end;A.refresh()
 end
 local elapsed=0
 function A.update_preview(dt)
  elapsed=elapsed+math.max(0,tonumber(dt) or 0)
  if elapsed<1/30 then return end
  local step=math.min(.5,math.max(1,math.floor(elapsed*40+.5))/8)
  elapsed=0
  if cfg.fluid_art and cfg.split_art then
   local target=G.CONTROLLER and G.CONTROLLER.dragging and G.CONTROLLER.dragging.target
   for card in pairs(cards)do
    if not card.removed and card.children then
     local old=card.jfus_pull or 0
     local d=card.jfus_shader_draft
     local demo=d and (d.pull_ticks or 0)>0
     if demo then d.pull_ticks=math.max(0,d.pull_ticks-step*2) end
     local held=demo or target==card or (card.states and card.states.drag and card.states.drag.is)
     local pull=held and math.min(1,old+step) or math.max(0,old-step)
     if old~=pull then card.jfus_pull=pull;safe(card) end
    end
   end
  end
  for card in pairs(samples)do
   if not card.removed and card.jfus_shader_draft then
    local _,sig=draft_values(card.jfus_shader_draft)
    if sig~=card.jfus_preview_signature then refresh_sample(card)end
   end
  end
 end
 -- Native Sprite:reset resolves an atlas by name. A generated atlas is not a
 -- registered game asset; recomposite from the newly loaded source atlases.
 if Sprite and type(Sprite.reset)=='function' then
  local reset=Sprite.reset
  Sprite.reset=function(self,...)
   local card=owners[self]
   if card and not card.removed and recipe(card) and card.children and (self==card.children.center or self==card.children.floating_sprite) then
    safe(card)
    if self.atlas and self.atlas.jfus_split then return end
    -- Both source layers were refreshed by safe. No second reset needed if
    -- a valid atlas is installed (transparent included).
    if self.atlas and self.atlas.image and (not self.atlas.name or G.ASSET_ATLAS[self.atlas.name]==self.atlas) then return end
   end
   return reset(self,...)
  end
 end
 -- Native sample of the draft artwork. Recompose only on changed settings,
 -- at most 30 times per second. Save/Reset update the real cards too.
 function A.shader_preview(draft)
  if not (G.P_CENTERS and CardArea and Card) then return nil end
  local sample
  for _,d in ipairs(D.list)do
   if d.a~=d.b and G.P_CENTERS[d.a] and G.P_CENTERS[d.b] and G.P_CENTERS[d.key] then
    sample=G.P_CENTERS[d.key]
    if not d.a:match('^j_aij_') and not d.b:match('^j_aij_') then break end
   end
  end
  sample=sample or G.P_CENTERS.j_caino
  if not sample then return nil end
  local area,card
  local ok,err=pcall(function()
   local w,h=G.CARD_W*0.80,G.CARD_H*0.80
   area=CardArea(0,0,w+0.20,h+0.10,{card_limit=1,card_w=w,type='shop',highlight_limit=0,fixed_limit=true})
   card=Card(0,0,w,h,nil,sample,{bypass_discovery_center=true,bypass_discovery_ui=true,bypass_lock=true})
   if not D.by_key[sample.key] then card.jfus_pair_art={a='j_caino',b='j_triboulet'} end
   card.jfus_preview=true;card.jfus_shader_sample=true;card.jfus_shader_draft=draft
   area:emplace(card);card.states.drag.can=false;card.states.click.can=false;card.states.hover.can=false;card.click=function()end
   -- The sample is stationary. Never apply these overrides to owned cards.
   area.align_cards=function(self)
    if not self.T or not card.T then return end
    local x=self.T.x+(self.T.w-card.T.w)/2
    local y=self.T.y+(self.T.h-card.T.h)/2
    card.T.x,card.T.y,card.T.r=x,y,0
    if card.VT then card.VT.x,card.VT.y,card.VT.r=x,y,0 end
   end
   area:align_cards()
   cards[card]=true;samples[card]=true
   refresh_sample(card)
   -- Explicitly unregister the transient card when a tab/overlay is removed.
   local remove=area.remove
   if type(remove)=='function' then area.remove=function(self,...)
    cards[card]=nil;samples[card]=nil;draft.pull_ticks=nil;card.jfus_shader_draft=nil
    if not next(samples) then sample_split=nil;sample_signature=nil end
    return remove(self,...)
   end end
  end)
  if not ok then
   if card then cards[card]=nil;samples[card]=nil end
   if area and area.remove then pcall(area.remove,area)elseif card and card.remove then pcall(card.remove,card)end
   log('Vista previa de shader: '..tostring(err));return nil
  end
  return area
 end
 A.split_stats=function()return split and split.stats() or 0 end
 local save=Card.save;Card.save=function(self,...)local data=save(self,...);data.jfus_art=self.jfus_art; if self.jfus_pair_art then data.jfus_pair_art={a=self.jfus_pair_art.a,b=self.jfus_pair_art.b} end; return data end
 local load=Card.load;Card.load=function(self,data,...)self.jfus_art=nil; self.jfus_pair_art=data.jfus_pair_art and {a=data.jfus_pair_art.a,b=data.jfus_pair_art.b} or nil; local r=load(self,data,...);safe(self);return r end
 local copy=copy_card;if type(copy)=='function'then copy_card=function(card,...)local r=copy(card,...);if r and card.jfus_pair_art then r.jfus_pair_art={a=card.jfus_pair_art.a,b=card.jfus_pair_art.b} end; if r then safe(r)end;return r end end
 return A
end
