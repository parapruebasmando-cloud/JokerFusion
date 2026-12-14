-- Ordinary Tarot: choose one original legendary from an owned Divine.
return function(D)
 local H=D.helpers
 local function ingredients()
  if not (G and G.GAME and G.jokers and G.STAGE==G.STAGES.RUN) then return end
  local h=G.jokers.highlighted or {};if #h~=1 then return end
  local v=h[1];local found=false
  for _,j in ipairs(G.jokers.cards or {}) do if j==v then found=true;break end end
  if not found or not H.live(v) or v.added_to_deck==false then return end
  local c=H.center(v);local def=c and D.by_key[c.key];if not def then return end
  local keys,seen={},{}
  for _,k in ipairs({def.a,def.b})do
   local a=G.P_CENTERS[k]
   if not seen[k] and a and a.set=='Joker' and not a.jfus_divine and (a.rarity==4 or a.rarity=='Legendary' or a.rarity=='legendary') and not (G.GAME.banned_keys and G.GAME.banned_keys[k]) then keys[#keys+1]=k;seen[k]=true end
  end
  if #keys>0 then return keys,def.name end
 end
 SMODS.Atlas{key='fusion_tarot',path='fusion_tarot.png',px=71,py=95}
 local def={key='linaje',set='Tarot',atlas='fusion_tarot',pos={x=0,y=0},cost=3,unlocked=true,discovered=true,config={},
  loc_txt={name='El linaje',text={'Selecciona un {C:attention}Divino{} de tus comodines','y elige uno de sus ingredientes','{C:legendary}Legendarios{} para crearlo.','{C:inactive}(Conservas el Divino){}'}},
  can_use=function()return ingredients()~=nil end,
  use=function()
   local keys,name=ingredients();if not keys then return end
   local q=G.GAME.jfus_choices or {};G.GAME.jfus_choices=q
   q[#q+1]={set='Joker',n=1,negative=false,non_divine=true,keys=keys,source='El linaje · '..name,fusion_ingredient=true}
  end}
 SMODS.Consumable(def)
 return def
end
