-- Unordered pair registry. No generated placeholder abilities.
return function(load,clone,log,mod)
 local H=load('divine/helpers.lua')()
 local E=load('divine/engine.lua')()(H)
 local A=load('divine/advanced.lua')()(H,E)
 local P=load('divine/polish.lua')()(H,E)
 local Live=load('divine/live.lua')()(load,H,clone)
 local Compact=load('divine/compact.lua')()(load,Live,clone)
 local Tips=load('divine/tooltip_info.lua')()(Live.financial)
 local B=load('divine/blueprint.lua')()(load,H,clone,log)
 local D={blueprint=B,live=Live,polish=P,advanced=A,engine=E,helpers=H,list={},by_key={},by_pair={},packs={},errors={}}

 local studio_params=load('divine/studio_parameters.lua')()
 studio_params.astronomia_infinita={fields={{id="p1_reps",key="p1_reps",label="Reactivaciones adicionales de Planetas",default=1,min=0,max=20,integer=true},{id="p1_num",key="p1_num",label="Numerador de probabilidad normal",default=5,min=0,max=100,integer=true},{id="p1_den",key="p1_den",label="Denominador de probabilidad normal",default=10,min=1,max=100,integer=true},{id="p1_neg_num",key="p1_neg_num",label="Numerador de probabilidad negativa",default=1,min=0,max=100,integer=true},{id="p1_neg_den",key="p1_neg_den",label="Denominador de probabilidad negativa",default=20,min=1,max=100,integer=true}},links={}}
 studio_params.dinastia={fields={{id="p1_base",key="p1_base",label="XMulti de primera anotación",default=2,min=1,max=100,integer=false},{id="p1_gain",key="p1_gain",label="XMulti por anotación siguiente",default=1,min=0,max=100,integer=false}},links={}}
 studio_params.ascendencia={fields={{id="p1_gain",key="p1_gain",label="XMulti permanente por anotación",default=0.05,min=0,max=100,integer=false}},links={}}
 studio_params.bendicion_vacio={fields={{id="p1_count",key="p1_count",label="Cartas negativas por jefe",default=3,min=0,max=100,integer=true},{id="p1_reps",key="p1_reps",label="Reactivaciones adicionales contra jefe",default=1,min=0,max=100,integer=true}},links={}}
 studio_params.yorick_pablillos={fields={{id="p1_step",key="p1_step",label="Cartas descartadas por carga",default=15,min=1,max=100000,integer=true},{id="p1_base",key="p1_base",label="Etiquetas iniciales por salto",default=2,min=0,max=20,integer=true},{id="p1_cap",key="p1_cap",label="Máximo de cargas gastadas",default=18,min=0,max=100,integer=true}},links={}}

 local function pair(a,b) if b<a then a,b=b,a end; return #a..':'..a..#b..':'..b end
 local art={j_caino=3,j_triboulet=4,j_yorick=5,j_chicot=6,j_perkeo=7}
 local names=load('divine/ingredient_names.lua')()
 -- All in Jest 0.7.4 registry keys, not the translated ingredient names.
 -- Keep recipe IDs and authored partner slugs unchanged for saves and redesigns.
 local aliases={j_aij_biancolleli='j_aij_biancolelli',j_aij_gonella='j_aij_gonnella',j_aij_nai_teh='j_aij_naiteh',j_aij_servilius='j_aij_servillus',j_aij_you_zhan='j_aij_yu_sze'}
 local function canonical(k)return aliases[k] or k end
 for old,new in pairs(aliases)do names[new]=names[old]end
 names.j_aij_biancolelli='Biancolelli';names.j_aij_servillus='Servilio';names.j_aij_yu_sze='Yu Sze'

 local edited=load('divine/descriptions.lua')()
 local literal_effects=load('divine/dong_literals.lua')()
 local Editorial=load('divine/editorial.lua')()()
 local Layout=load('divine/description_layout.lua')()()
 -- Fall back to original text and formatting for independent future packs.
 local function ingredient_name(k)
  local center=G and G.P_CENTERS and G.P_CENTERS[k]
  return names[k] or (center and center.name) or k
 end
 local function valid(d)
  assert(type(d)=='table' and type(d.id)=='string' and d.id:match('^[a-z0-9_]+$'),'ID invalido')
  assert(type(d.a)=='string' and d.a:match('^j_') and type(d.b)=='string' and d.b:match('^j_'),'Ingredientes invalidos: '..d.id)
  assert(type(d.name)=='string' and #d.name>0 and type(d.desc)=='table' and #d.desc>0 and type(d.state)=='table' and type(d.calculate)=='function','Definicion incompleta: '..d.id)
  assert(d.passive==nil or type(d.passive)=='function','Passive invalido: '..d.id)
  for _,line in ipairs(d.desc) do assert(type(line)=='string','Descripcion invalida: '..d.id) end
  return 'j_jfus_div_'..d.id,pair(d.a,d.b)
 end
 -- The old reverse recipe remains registered only for saved cards.
 local function legacy(d) return d.id=='reinado_mortal' and d.a=='j_triboulet' and d.b=='j_caino' end
 local approved=load('divine/approved.lua')()
 local paths,auto=load('divine/manifest.lua')(),false
 D.auto=auto
 for _,path in ipairs(paths) do
  -- Validate the entire pack before committing any recipes. A broken expansion
  -- cannot partially overwrite an earlier pack or prevent other packs loading.
  local ok,defs=pcall(function()
   local factory=load(path)()
   assert(type(factory)=='function','El archivo debe devolver function(H)')
   local entries=factory(H)
   assert(type(entries)=='table' and #entries>0,'Paquete vacio o invalido')
   local keys,pairs_seen={},{}
   local count=0
   for i in pairs(entries) do assert(type(i)=='number' and i>=1 and i<=#entries and i%1==0,'Lista de recetas invalida'); count=count+1 end
   assert(count==#entries,'Lista con huecos')
   for _,d in ipairs(entries) do
    d.authored_a,d.authored_b=d.a,d.b;d.a,d.b=canonical(d.a),canonical(d.b)
    local k,p=valid(d)
    assert(not D.by_key[k] and not keys[k],'ID duplicado: '..d.id)
    if not legacy(d) then assert(not D.by_pair[p] and not pairs_seen[p],'Receta duplicada: '..d.id); pairs_seen[p]=true end
    keys[k]=true
   end
   return entries
  end)
  if ok then
   for _,d in ipairs(defs) do
    if approved[d.id] and not legacy(d) then
    local k,p=valid(d); d.key=k; D.by_key[k]=d; d.legacy=legacy(d); if not d.legacy then D.by_pair[p]=d end; D.list[#D.list+1]=d
    end
   end
   D.packs[#D.packs+1]={path=path,count=#defs}; B.load(path)
  else
   local msg=path..': '..tostring(defs); D.errors[#D.errors+1]=msg; log(msg)
  end
 end
 -- New definition is loaded after all existing packs, preserving every old ID.
 local R=load('divine/dong_redesign.lua')()(H,D,log,load('compat_repetitions.lua')());D.dong=R
 local text=load('divine/dong_text.lua')()
 local Copy=load('divine/copy_policy.lua')()(H,B,clone,log);D.copy_policy=Copy
 for _,d in ipairs(D.list)do R.apply(d,text)end
 D.rework=load('divine/rework_070.lua')()(H,D,function(h,d,defs)
  local old=load('divine/rework_074.lua')()(h,d,defs);local new=load('divine/rework_075.lua')()(h,d,defs);local latest=load('divine/rework_0710.lua')()(h,d,defs);load('divine/rework_0714.lua')()(h,d,defs);local follow=load('divine/rework_0715.lua')()(h,d,defs)
  local batch=load('divine/rework_0719.lua')()(h,d,defs,load('divine/text_0719.lua')())
  local final=load("divine/rework_0720.lua")()(h,d,defs,load("divine/text_0720.lua")())
  return {context=function(c)old.context(c);new.context(c)end,install=function()old.install();new.install();latest.install();follow.install();batch.install();final.install()end,can_sell_key=old.can_sell_key}
 end);D.rework.apply()
 local oldrows=Live.rows;Live.rows=function(def,card)
  local rows=def.dong_spec and R.rows(def,card)or oldrows(def,card)
  local function fmt_part(n)return (string.format('%.6f',n):gsub('0+$',''):gsub('%.$',''):gsub('%.',','))end
  for i,row in ipairs(rows)do
   local p=row.jfus_parts
   if p then
    local base=R.amount(card,nil,p.field,p.base);local total=R.amount(card,nil,p.field,p.base+p.extra)
    row.value=(p.prefix or '')..fmt_part(base)..p.suffix..(p.prefix and ' habitual + ' or ' habituales + ')..fmt_part(total-base)..p.suffix..' de la ronda'
   else rows[i]=R.row(card,row)end
  end
  return rows
 end

 function D.reworks_only()return true end
 function D.is_reworked(d)return d~=nil and not d.legacy and type(d.rework)=='table' end
 local approved_text=load("divine/approved_text.lua")()

 function D.is_approved(d)
  if not d or d.legacy then return false end
  return approved[d.id]==true
 end
 function D.is_reviewed(d)return D.is_reworked(d) or (d~=nil and not d.legacy and approved[d.id]==true) end
 function D.mode_allows(key)
  local d=D.by_key[key]
  if type(key)=='string' and key:match('^j_jfus_div_') then return D.is_approved(d) end
  return true
 end
 function D.rework_count()local n=0;for _,d in ipairs(D.list)do if D.is_reworked(d)then n=n+1 end end;return n end
 E.allow_new_key=D.mode_allows
 function D.available(d,external)
  if not d or not G.P_CENTERS or not D.mode_allows(d.key) then return false end
  if external==false and (d.a:match('^j_aij_') or d.b:match('^j_aij_')) then return false end
  local a,b=G.P_CENTERS[d.a],G.P_CENTERS[d.b]
  local function legendary(c) return c and c.set=='Joker' and (c.rarity==4 or c.rarity=='Legendary' or c.rarity=='legendary') end
  return legendary(a) and legendary(b) and G.P_CENTERS[d.key]~=nil and not (G.GAME and G.GAME.banned_keys and G.GAME.banned_keys[d.key])
 end
 function D.lookup(a,b,external) local d=a and b and D.by_pair[pair(canonical(a),canonical(b))]; if D.available(d,external) then return d end end
 function D.keys(external) local keys={}; for _,d in ipairs(D.list) do if not d.legacy and D.available(d,external) then keys[#keys+1]=d.key end end; return keys end
 function D.uses(key,external)
  key=canonical(key)
  local out={}; for _,d in ipairs(D.list) do if not d.legacy and (d.a==key or d.b==key) and D.available(d,external) then out[#out+1]=d end end
  table.sort(out,function(a,b) local x=a.a==key and a.b or a.a; local y=b.a==key and b.b or b.a; return x==y and a.key<b.key or x<y end); return out
 end
 function D.count() local n=0; for _,d in ipairs(D.list) do if not d.legacy then n=n+1 end end; return n end
 -- Optional claim effects execute only for the owner of that specific reward.
 -- Reserved owners retain their saved state; no other recipe is evaluated.
 function E.on_claim(entry,new)
  local uid=entry.claim_owner
  for _,card in ipairs(H.cards(G.jokers))do
   local center=H.center(card);local d=center and D.by_key[center.key];local state=card.ability and card.ability.extra
   if d and d.on_claim and type(state)=='table' and state.uid==uid then d.on_claim(state,new);return end
  end
  for _,stored in ipairs(G.GAME.jfus_reserve or {})do
   local d=D.by_key[stored.key];local state=stored.data and stored.data.ability and stored.data.ability.extra
   if d and d.on_claim and type(state)=='table' and state.uid==uid then d.on_claim(state,new);return end
  end
 end
 function E.on_alternative(entry)
  for _,card in ipairs(H.cards(G.jokers))do
   local center=H.center(card);local d=center and D.by_key[center.key];local state=card.ability and card.ability.extra
   if d and d.on_alternative and type(state)=='table' and state.uid==entry.claim_owner then d.on_alternative(state);return true end
  end
  for _,stored in ipairs(G.GAME.jfus_reserve or {})do
   local d=D.by_key[stored.key];local state=stored.data and stored.data.ability and stored.data.ability.extra
   if d and d.on_alternative and type(state)=='table' and state.uid==entry.claim_owner then d.on_alternative(state);return true end
  end
  return false
 end
 function D.register()
  local destroyed=HEX('992C34')
  if type(loc_colour)=='function' then
   pcall(loc_colour,'mult')
   local colours=G and G.ARGS and G.ARGS.LOC_COLOURS
   if colours then colours.jfus_power=(G.C and G.C.PURPLE) or HEX('9254CC');colours.gold=colours.gold or (G.C and G.C.GOLD) or HEX('D3A44A');Layout.power='jfus_power' else Layout.power='mult' end
  end
  SMODS.Rarity{key='divine',loc_txt={name='Divino'},badge_colour=HEX('C394ED'),default_weight=0}
  for _,d in ipairs(D.list) do
   local def=d
   local lines=clone(def.rework and def.desc or def.dong_text or edited[def.id] or def.desc)
   if def.dong_spec and not def.rework then lines=Editorial.dong_lines(lines) end
   if not def.rework and (def.dong_spec or not edited[def.id]) then for i,line in ipairs(lines) do lines[i]=P.style(line) end end
   local bindings,used
   if def.rework then bindings,used={},{} elseif not def.dong_spec then lines,bindings,used=Compact.compile(def,lines)
    if Editorial.target(def)then used['Deuda actual']=true end
   end
   for i,line in ipairs(lines)do
    lines[i]=line:gsub('C:jfus_destroy','V:1'):gsub('([,{])S:', '%1s:'):gsub('({X:mult,C:white})(#(%d+)#)({})',function(tag,body,n,close)
     local k=bindings and bindings[tonumber(n)-3]
     if k and (k:lower():find('exponente',1,true) or (k=='Base' and def.id=='bebe_dor')) then tag='{X:'..Layout.power..',C:white}' end
     return tag..body..close
    end):gsub('({C:mult})(#(%d+)#)([^{}]*)({})',function(tag,body,n,tail,close)
     local k=bindings and bindings[tonumber(n)-3]
     if k and k:lower():find('exponente',1,true) then return '{X:'..Layout.power..',C:white}'..body..close..(tail~='' and tag..tail..close or '') end
     return tag..body..tail..close
    end)
   end
   local tips=Tips.keys(def,lines)
   -- Turn verified literal scoring rewards into per-instance localization vars.
   -- Leave growth steps and condition thresholds untouched, even if their number
   -- happens to equal a scoring reward.
   local literals={};local known=not def.rework and not def.dong_spec and literal_effects[def.id]
   if known then
    for i,line in ipairs(lines)do
     local lower=line:lower()
     if not(lower:find('suma',1,true)or lower:find('aumenta',1,true)or lower:find('inicial',1,true)or lower:find('increment',1,true))then
      lines[i]=line:gsub('({[^}]+})([^{}]+)({})',function(tag,body,closing)
       local field=tag:find('X:mult',1,true)and'xmult'or tag:find('C:chips',1,true)and'chips'or tag:find('C:mult',1,true)and'mult'or tag:find('C:money',1,true)and'dollars'
       local prefix,num,tail=body:match('^([+X$])(%d+[,.]?%d*)(.*)$')
       if field and num and ((field=='xmult'and prefix=='X')or (field=='dollars'and prefix=='$')or ((field=='chips'or field=='mult')and prefix=='+'))then
        local n=tonumber((num:gsub(',','.')))
        if known[field]and known[field][n]then
         literals[#literals+1]={field=field,n=n};return tag..prefix..'#'..(3+#(bindings or {})+#literals)..'#'..tail..closing
        end
       end
       return tag..body..closing
      end)
     end
    end
   end
   local schema=not def.rework and studio_params[def.id];local studio_slots={};local studio_order={}
   if schema and def.id=='astronomia_infinita' then
    for i,f in ipairs(schema.fields)do studio_order[i]=f;studio_slots[f.key]=15+i end
   elseif schema then
    for _,f in ipairs(schema.fields)do
     local key=f.key;local slot=3+#(bindings or {})+#literals+#studio_order+1
     local used_param=false
     for i,line in ipairs(lines)do lines[i]=line:gsub('~studio:'..key..'~',function()used_param=true;return '#'..slot..'#'end)end
     if used_param then studio_order[#studio_order+1]=f;studio_slots[key]=slot end
    end
    for _,f in ipairs(schema.fields)do
     if not studio_slots[f.key] then studio_order[#studio_order+1]=f;studio_slots[f.key]=3+#(bindings or {})+#literals+#studio_order end
    end
   end
   lines[#lines+1]='{C:inactive,s:0.85}'..ingredient_name(def.a)..' + '..ingredient_name(def.b)..'{}'
   local ax=art[def.a] or art[def.b] or 3
   local center={key='div_'..def.id,rarity='jfus_divine',atlas='Joker',prefix_config={atlas=false},pos={x=ax,y=8},soul_pos={x=ax,y=9},cost=40,unlocked=true,discovered=true,
    blueprint_compat=Copy.compat(def),eternal_compat=def.eternal_compat~=false,perishable_compat=true,config={extra=clone(def.state)},jfus_divine=true,jfus_no_ability_fusion=true,dongtong_compat=false,
    loc_txt={name=def.name,text=def.rework and (def.rework.studio_revision=='rw070.10' or def.rework.studio_revision=='rw071.4' or def.rework.studio_revision=='rw071.5' or def.rework.studio_revision=='rw071.7' or def.rework.studio_revision=='rw071.9' or def.rework.studio_revision=='rw072.0') and Layout.explicit(lines) or Layout.apply(Editorial.blocks(lines,def))},in_pool=function() return false end,
    loc_vars=function(self,info,card)
     local s=card and card.ability and card.ability.extra or def.state or {}
     local function display(v)
      if v==nil then return 0 end
      if type(v)=='number' and v==v and math.abs(v)<1e9 then
       if v%1~=0 then return (string.format('%.6f',v):gsub('0+$',''):gsub('%.$',''):gsub('%.',',')) end
       return v
      end
      if type(number_format)=='function' and (type(v)=='number' or type(v)=='table' or type(v)=='cdata' or type(v)=='userdata') then local ok,res=pcall(number_format,v); if ok and (type(res)=='number' or type(res)=='string') and tostring(res):match('%S') then return res end end
      if type(v)=='cdata' or type(v)=='userdata' then return tostring(v) end
      return v
     end

     if not def.rework then Tips.enqueue(info,tips,display) end
     if type(info)=='table' and card and H.active(card) then
      local incoming=R.percent(card,nil,'mult');local native=R.native_factor(card)
      if incoming>0 then info[#info+1]={set='Other',key='jfus_dong_received_boost',vars={display(incoming)}} end
      if native>1 then info[#info+1]={set='Other',key='jfus_dongtong_boost',vars={native}} end
      if incoming>0 or native>1 then
       local last=R.last_effects(card)
       for _,k in ipairs({'xmult','xchips'})do if last[k]then info[#info+1]={set='Other',key='jfus_dong_last_'..k,vars={display(last[k].base),display(last[k].value)}}end end
      end
     end
     if def.rework then local vars=def.rework.vars(s,card);vars.colours={destroyed};return {vars=vars} end
     if def.dong_spec then
      local vals,ds=R.values(def,card)
      vals[1]=R.amount(card,nil,'repetitions',vals[1]);vals[2]=vals[1]+1
      -- Base plus condition formula in the description; the contextual total
      -- remains visible separately when it differs. Do not scale saved state.
      vals[4]=R.amount(card,nil,'repetitions',def.dong_spec.rework_fixed and (def.dong_spec.fixed_param and (ds.p1_reps or def.dong_spec.r) or def.dong_spec.r) or ((ds.life~=nil and ds.life<=0) and 0 or ds.r))+1
      vals[5]=(ds.life~=nil and ds.life<=0) and 0 or ds.b
      vals[6]=(def.dong_family=='f' and def.dong_partner=='perkeo') and R.copy_probability(card,ds) or ""
      local debt=ds.limit or 0
      if def.dong_spec.passive then local ok,ps=pcall(def.dong_spec.passive,ds,card);if ok and type(ps)=='table' then debt=ps.debt or debt end end
      vals[7]='$'..tostring(display(R.amount(card,nil,'debt',debt)))
      vals[8]=ds.gain or 10
      vals[9]=tostring((ds.acts or 0)%10)..'/10'
      vals[10]=tostring((ds.uses or 0)%10)..'/10'
      vals[11]=tostring((ds.hands or 0)%25)..'/25'
      vals[12]=R.amount(card,nil,'levels',ds.levels or 1)
      vals[13]=ds.life or 0
      vals[14]=ds.extra or 0
      vals[15]=ds.difficulty or 1
      local fmt={};for i,v in ipairs(vals)do fmt[i]=display(v)end;fmt.colours={destroyed}
      if def.id=='astronomia_infinita' then for _,f in ipairs(studio_order)do local v=ds[f.key];if v==nil then v=f.default end;fmt[studio_slots[f.key]]=display(v)end;fmt[21]=R.copy_probability(card,ds,true)end
      if type(info)=='table' then
       if def.dong_family~='t' then info[#info+1]={set='Other',key='jfus_dong_planet_replay',vars={fmt[1],fmt[2]}}end
       if def.dong_family~='f' then info[#info+1]={set='Other',key='jfus_dong_redesign_boost',vars={fmt[3]}}end
       if def.dong_family=='f' and def.dong_partner=='perkeo' then info[#info+1]={set='Other',key='jfus_dong_copy_rules'}end
      end
      return {vars=fmt,main_end=Compact.footer(Editorial.dong_rows(def,Live.rows(def,card),vals,vals))}
     end
     local deck=G and G.GAME and G.GAME.jfus_challenge_deck
     if deck and deck.kind=='mortality' and type(info)=='table' then
      local birth=card and card.ability and card.ability.jfus_mortal_birth
      local left=math.max(0,3-((deck.bosses or 0)-(birth or deck.bosses or 0)))
      info[#info+1]={set='Other',key='jfus_mortality_deck',vars={left}}
     end
     local initial={display(s.x),display(s.y),display(s.z)}
     if def.id=='astronomia_infinita' then
      local numerator,denominator=(s.x or 50)/50,2
      if SMODS and type(SMODS.get_probability_vars)=='function' then
       local ok,n,d=pcall(SMODS.get_probability_vars,card,numerator,denominator,'jfus_astronomia_infinita')
       if ok and n~=nil and d~=nil then numerator,denominator=n,d end
      else numerator=numerator*(G and G.GAME and G.GAME.probabilities and G.GAME.probabilities.normal or 1) end
      local function probability_display(v)
       if type(v)=='number' and v%1==0 and math.abs(v)<1e9 then return string.format('%.0f',v) end
       return tostring(display(v))
      end
      initial[1]=probability_display(numerator)..' de '..probability_display(denominator)
     elseif def.id=='perkeo_killigrew' then initial[2]=display((s.y or 0)%10) end
     -- Inline old-style variables are typed by their surrounding localization tag.
     for _,line in ipairs(lines)do
      for tag,body in line:gmatch('{([^}]+)}([^{}]*)')do
       for rawindex in body:gmatch('#(%d+)#')do local idx=tonumber(rawindex)
        if idx<=3 and (type(({s.x,s.y,s.z})[idx])=='number'or type(({s.x,s.y,s.z})[idx])=='table' or type(({s.x,s.y,s.z})[idx])=='cdata' or type(({s.x,s.y,s.z})[idx])=='userdata') and not (def.id=='astronomia_infinita'and idx==1)then
         local field=tag:find('X:mult',1,true)and(body:find('^',1,true)and'emult'or'xmult')or tag:find('C:chips',1,true)and'chips'or tag:find('C:mult',1,true)and'mult'or tag:find('C:money',1,true)and'dollars'or ((def.id=='repeticion_final' and idx==1 or def.id=='ultimo_acto'and idx==2)and'repetitions')
         if field then initial[idx]=display(R.amount(card,nil,field,({s.x,s.y,s.z})[idx]))end
        end
       end
      end
     end
     local vars,rest=Compact.values(def,card,bindings,used,initial)
     for i,v in ipairs(literals)do vars[3+#(bindings or {})+i]=display(R.amount(card,nil,v.field,v.n))end
     for _,f in ipairs(studio_order)do local v=s[f.key];if v==nil then v=f.default end;vars[studio_slots[f.key]]=display(R.parameter(card,def.id,f.key,v)*(f.scale or 1)) end
     if def.id=='yorick_pablillos' then local step=s.p1_step or 15;vars[4]=tostring((s.n or 0)%step)..'/'..step end
     vars.colours={destroyed};return {vars=vars,main_end=Compact.footer(rest)}
    end,
    add_to_deck=def.acquire and function(self,card,from_debuff)
     if not card.jfus_preview and not card.jfus_virtual and card.ability and card.ability.extra then
      local ok,err=pcall(def.acquire,card.ability.extra,card);if not ok then log(def.id..' acquire: '..tostring(err)) end
     end
    end or nil,
    update=def.update and function(self,card,dt)
     if not (G and G.GAME and H.active(card) and card.ability and card.ability.extra) then return end
     local ok,err=pcall(def.update,card.ability.extra,card);if not ok and not card.jfus_update_error then card.jfus_update_error=true;log(def.id..' update: '..tostring(err)) end
    end or nil,
    calculate=function(self,card,context)
     if card.jfus_preview or card.debuff or card.area~=G.jokers then return end
     if context.blueprint then return Copy.calculate(def,card,context,R) end
     if not Copy.begin_normal(def,card) then return end
     local state=card.ability.extra; local old=P.snapshot(state); P.enter(card)
     R.enter(card,context);local ok,ret=pcall(def.calculate,state,context,card);R.leave(); local msg=P.leave(); Copy.end_normal(def,card)
     if not ok then if not card.jfus_div_error then log(def.id..': '..tostring(ret)); card.jfus_div_error=true end; return end
     ret=R.boost(ret,context,card,1)
     Live.record(card,context,ret)
     P.feedback(card,context,old,P.snapshot(state),msg,ret)
     return ret
    end}
   def.studio_bindings=bindings;def.studio_literals=literals;def.studio_parameters=schema;def.studio_slots=studio_slots;def.studio_order=studio_order
   if def.dong_spec then def.studio_dong_state=R.initial_state(def) end
   -- Keep legacy localization slot indexes; link newly configurable literals explicitly.
   local function p1slot(k)return '#'..assert(studio_slots[k])..'#'end
   if def.id=='dinastia' then center.loc_txt.text={{"{C:attention}Reyes{} y {C:attention}Reinas{} que anoten dan","{X:mult,C:white}X"..p1slot('p1_base').."{} Multi en la primera anotación,","aumentado en {X:mult,C:white}"..p1slot('p1_gain').."{} por cada anotación siguiente.","Incluye reactivaciones.","Se reinicia cada {C:chips}mano{}.","{C:inactive,s:0.85}Triboulet + Triboulet{}"}} end
   if def.id=='ascendencia' then center.loc_txt.text={{"Cada carta anotada suma {X:mult,C:white}"..p1slot('p1_gain').."{} al XMulti","permanente de todas las cartas de su rango.","{C:inactive,s:0.85}Antonio + Antonio{}"}} end
   if def.id=='bendicion_vacio' then center.loc_txt.text={{"Al seleccionar un {X:black,C:mult}jefe{} vuelve","{C:dark_edition}Negativas{} "..p1slot('p1_count').." cartas sin edición del mazo."},{"Las cartas de juego Negativas son inmunes al","debilitamiento y contra jefes se reactivan "..p1slot('p1_reps').." veces.","{C:inactive,s:0.85}Chicot + Zerco{}"}} end
   if def.id=='yorick_pablillos' then center.loc_txt.text={{"Cada {C:red}"..p1slot('p1_step').." cartas descartadas{} da una carga.","Al omitir una ciega crea "..p1slot('p1_base').." etiquetas al azar,","más 1 por carga gastada (hasta "..p1slot('p1_cap').." cargas).","{C:inactive,s:0.85}(#4#){}","{C:inactive,s:0.85}Yorick + Pablillos{}"}} end
   if approved_text[def.id] then
    local function slots(t,r)r=r or {};for _,v in ipairs(t)do if type(v)=='table'then slots(v,r)else for n in v:gmatch('#(%d+)#')do r[n]=true end end end;return r end
    local a,b=slots(center.loc_txt.text),slots(approved_text[def.id]);local same=true;for k in pairs(b)do if not a[k]then same=false end end
    if same then center.loc_txt.text=approved_text[def.id] end
   end

   SMODS.Joker(center)
  end
 end
 return D
end
