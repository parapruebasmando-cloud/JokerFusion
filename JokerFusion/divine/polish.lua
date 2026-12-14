-- Shared API 5: fixed random offers, safe origin tracking and feedback.
return function(H,E)
 local P={}
 local stack={}
 local function signal(msg) local card=stack[#stack]; if card then card.jfus_feedback=msg end end
 function P.enter(card) stack[#stack+1]=card; card.jfus_feedback=nil end
 function P.leave() local card=table.remove(stack); return card and card.jfus_feedback end
 function H.feedback(msg) signal(msg or 'Mejorado!') end
 function H.held(c) return c.individual and c.cardarea==G.hand and c.other_card and not c.other_card.debuff and not c.end_of_round and not c.repetition end
 function H.enhanced(v) local a=H.center(v); return a and a.set=='Enhanced' end
 function H.stone(v) local a=H.center(v);return a and a.key=='m_stone' end
 function H.queen(v) return H.rank(v)==12 end
 function H.buff_card(v,chips,mult,reps) if chips~=0 then H.buff(v,'perma_bonus',chips) end;if mult~=0 then H.buff(v,'perma_mult',mult) end;if reps~=0 then H.buff(v,'jfus_perma_reps',reps) end end
 function H.buff_deck(filter,chips,mult,reps) for _,v in ipairs(H.cards(G.playing_cards,filter)) do H.buff_card(v,chips,mult,reps) end end
 function H.money(n) if n>0 and type(ease_dollars)=='function' then ease_dollars(n);signal('+$'..tostring(n)) end end
 function H.scale_boss(f) local b=H.boss();if b and b.chips then b.chips=b.chips*f;if number_format then b.chip_text=number_format(b.chips) end;signal('Ciega ajustada') end end
 function H.exponent(x) if mult and x>1 then return {mult=mult^x-mult} end end
 function H.sold_joker(c) local v=c.card;return c.selling_card and H.clean_event(c) and H.center(v) and H.center(v).set=='Joker' end
 function H.action(c,each_discard,no_win) if not H.clean_event(c) then return false end;return c.before or (each_discard and H.discard(c) or not each_discard and c.pre_discard and not c.hook) or c.using_consumeable or (c.buying_card and H.center(c.card) and H.center(c.card).set=='Joker') or (not no_win and H.round_end(c)) end
 function H.rarities(r,n) local out={};for i=1,n do out[i]=r end;return out end
 local function matches(r,v) local a=v.rarity;return a==r or a==({'Common','Uncommon','Rare','Legendary'})[r] or a==({'common','uncommon','rare','legendary'})[r] end
 local function eligible(v) return not v.jfus_divine and not v.no_pool_flag and not v.no_doe and not v.demo end
 function H.offer(set,types,n,negative,source,random_edition)
  local keys,used={},{}; local stream='offer_'..source
  for _,r in ipairs(types) do local pool=H.pool(set=='Joker' and 'Joker' or r,function(v) return (set~='Joker' or eligible(v) and matches(r,v)) and not used[v.key] end); local k=H.pick(pool,1,stream)[1];if k then used[k]=true;keys[#keys+1]=k end end
  if #keys==0 then return false end
  local queue=G.GAME.jfus_choices or {};G.GAME.jfus_choices=queue;queue[#queue+1]={set=set,n=math.min(n,#keys),negative=not not negative,source=source,keys=keys,random_edition=not not random_edition};signal('Premio disponible');return true
 end
 -- Base tags may have a mod owner after Steamodded take_ownership.
 local standard={};for _,k in ipairs({'uncommon','rare','negative','foil','holo','polychrome','investment','voucher','boss','standard','charm','meteor','buffoon','handy','garbage','ethereal','coupon','juggle','d_six','top_up','skip','economy','speed'})do standard['tag_'..k]=true end
 function H.standard_tag(v,k) return k:match('^tag_') and k~='tag_double' and k~='tag_orbital' and (standard[k] or not v.mod) and not (v.config and v.config.aij and v.config.aij.upgrade) end
 function H.random_tags(n,key,origin)
  local pool=H.tag_keys(H.standard_tag);local made=0
  for i=1,n do local k=H.pick(pool,1,key)[1];if k and H.tag(k,1,origin) then made=made+1 end end;return made
 end
 function H.random_spawn(set,n,negative,key,filter,origin)
  local pool=H.pool(set,filter);local made=0
  for i=1,n do
   local k=H.pick(pool,1,key)[1]
   if k then if H.spawn(set,k,negative,origin) then made=made+1 end
   elseif negative and not filter and (set=='Tarot' or set=='Planet' or set=='Spectral') then
    if H.queue_negative_consumable(set,nil,origin,key) then made=made+1 end
   end
  end
  return made
 end
 function H.store_rarity(s,c)
  if not H.clean_event(c) or not (c.selling_card or c.joker_type_destroyed) then return end
  local v=c.card;local a=H.center(v);if not a or a.set~='Joker' or a.jfus_divine or not v.ability or v.ability.jfus_rarity_spawn or v.ability.jfus_rarity_counted then return end
  -- Count once per card per Divine (sale can also trigger destruction).
  s.seen=s.seen or {}; local id=v.unique_val or v.ID or v.ability.jfus_rarity_uid
  if not id then G.GAME.jfus_rarity_serial=(G.GAME.jfus_rarity_serial or 0)+1;id='jf'..G.GAME.jfus_rarity_serial;v.ability.jfus_rarity_uid=id end
  id=tostring(id);if s.seen[id] then return end;s.seen[id]=true
  s.credits=s.credits or {};s.credits[#s.credits+1]=a.rarity;signal('Carga de rareza')
 end
 function H.consume_rarity(s,n,key) s.credits=s.credits or {};local made=0;for i=1,math.min(n,#s.credits) do local r=s.credits[1];local pool=H.pool('Joker',function(v)return eligible(v) and v.rarity==r end);local k=H.pick(pool,1,key)[1];if not k then break end;if H.spawn('Joker',k,true,'jfus_rarity_spawn') then table.remove(s.credits,1);made=made+1 else break end end;return made end
 -- Track generated spectral use through queued native effects. Conservatively exclude
 -- all destruction during the active consumable use; reset on next hand/discard/use.
 function H.origin_context(c)
  if not H.clean_event(c) then return end
  if c.using_consumeable then local v=c.consumeable;G.GAME.jfus_spectral_origin=v and v.ability and v.ability.jfus_bluet or nil
  elseif c.before or c.pre_discard or c.setting_blind or c.end_of_round then G.GAME.jfus_spectral_origin=nil end
 end
 function H.own_spectral_destruction(c,card) return H.removed(c) and (G.GAME.jfus_spectral_origin or (c.consumeable and c.consumeable.ability and c.consumeable.ability.jfus_bluet)) end
 function P.install()
  local use=Card and Card.use_consumeable
  if use then Card.use_consumeable=function(self,...) if G and G.GAME and not self.jfus_preview then G.GAME.jfus_spectral_origin=self.ability and self.ability.jfus_bluet or nil end; return use(self,...) end end
 end
 -- Route helper side effects into native status text, but do not change return effects.
 for name,msg in pairs({spawn='Creando carta',spawn_consumable='Creando consumible',queue_choice='Premio disponible',tag='Etiqueta',buff='Mejorado!',buff_rank='Mejorado!',level_planet='Nivel +',destroy='Sacrificio',level='Nivel +',adjust_round='Recuperado',duplicate_tag='Etiquetas',copy_playing='Copia',sacrifice='Sacrificio',disable_boss='Jefe desactivado'}) do
  local orig=H[name];local label,kind=msg,name;if orig then H[name]=function(...) local r=orig(...);if r~=false and r~=0 and (r~=nil or kind=='adjust_round') then signal(label) end;return r end end
 end
 local function fingerprint(v,seen) if type(v)~='table' then return tostring(v) end;seen=seen or {};if seen[v] then return '<cycle>' end;seen[v]=true;local a={};for k,x in pairs(v) do if type(x)~='function' then a[#a+1]=tostring(k)..'='..fingerprint(x,seen) end end;table.sort(a);return table.concat(a,'|') end
 P.snapshot=fingerprint
 function P.feedback(card,context,old,new,msg,ret)
  if not H.clean_event(context) or context.joker_main or context.final_scoring_step or context.repetition or not (msg or old~=new) then return end
  if ret and (ret.message or ret.chips or ret.mult or ret.xmult or ret.xchips or ret.dollars or ret.repetitions) then return end
  if type(card_eval_status_text)=='function' and G.C then pcall(card_eval_status_text,card,'extra',nil,nil,nil,{message=msg or (context.setting_blind and 'Actualizado' or context.end_of_round and 'Actualizado' or context.remove_playing_cards and 'Mejorado!' or 'Progreso'),colour=G.C.GREEN}) end
 end
 -- Native text markup, applied only to unformatted text fragments.
 function P.style(line)
  local a,b=line:find('{[^}]+}.-{}')
  if a then return P.style(line:sub(1,a-1))..line:sub(a,b)..P.style(line:sub(b+1)) end
  if line:find('{',1,true) then return line end
  -- Fallback for packs without an authored player-facing localization.
  line=line:gsub('%f[%a]puntuar%f[%A]','anotar'):gsub('puntúe','anote'):gsub('puntúen','anoten'):gsub('puntúa','anota'):gsub('%f[%a]factor%f[%A]','multiplicador'):gsub('vale poseído','vale que poseas')
  local out={};local i=1;local prev=''
  while i<=#line do
   local tail=line:sub(i);local token=tail:match('^[Xx][#%d][%d#.,]*') or tail:match('^%^[#%d][%d#.,]*') or tail:match('^%$[#%d][%d#.,]*') or tail:match('^[+-]?#%d+#') or tail:match('^[+-]?%d+[.,]?%d*%%?') or tail:match('^%a+')
   if not token then out[#out+1]=line:sub(i,i);i=i+1 else
    token=token:gsub('[,.]+$','');local low=token:lower();local rest=tail:sub(#token+1):lower();local style
    if token:match('^[Xx][#%d]') then style=rest:match('^%s+fichas') and 'X:chips,C:white' or 'X:mult,C:white' elseif token:sub(1,1)=='^' then style='X:mult,C:white' elseif token:sub(1,1)=='$' then style='C:money' elseif low=='multi' or low=='mult' or low=='xmulti' then style='C:mult' elseif low=='fichas' then style='C:chips' elseif ({destruir=true,destruida=true,destruidas=true,destruido=true,destruidos=true,destruye=true,destruyen=true,autodestruye=true})[low] then style='V:1' elseif ({negativo=true,negativa=true,negativos=true,negativas=true})[low] then style='C:dark_edition' elseif token:match('[#%d]') and not token:match('^%a') then style=rest:match('^%s+al%s+xmulti') and 'X:mult,C:white' or rest:match('^%s+multi') and 'C:mult' or rest:match('^%s+fichas') and 'C:chips' or 'C:attention' elseif ({comodin=true,comodines=true,ciega=true,ciegas=true,jefe=true,jefes=true,figura=true,figuras=true,mano=true,manos=true,descarte=true,descartes=true,planeta=true,planetas=true,etiqueta=true,etiquetas=true,reina=true,reinas=true,rey=true,reyes=true,tarot=true,espectral=true,negativo=true,negativos=true,negativa=true,negativas=true,raro=true,legendario=true,divino=true})[low] then style='C:attention' end
    out[#out+1]=style and ('{'..style..'}'..token..'{}') or token;i=i+#token
   end
  end
  return table.concat(out)
 end
 return P
end
