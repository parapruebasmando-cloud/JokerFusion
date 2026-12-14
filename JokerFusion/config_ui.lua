-- Native Steamodded configuration tabs, separate short pages.
return function(mod,cfg,S,ui,save,refresh,text,row,button,preview_builder)
 local drafts={}
 local elapsed=0
 local last_clock
 -- Auto-save uses the actual Save callback, not the separate preview cache.
 local function update_shader(dt)
  local clock=love and love.timer and love.timer.getTime
  if type(clock)=="function" then
   local now=clock();if last_clock then dt=now-last_clock end;last_clock=now
  end
  elapsed=elapsed+math.max(0,tonumber(dt) or 0)
  -- A drag changes only the sample. Commit once after mouse release.
  if love and love.mouse and love.mouse.isDown and love.mouse.isDown(1) then return end
  if elapsed<0.10 then return end
  elapsed=0
  local d=drafts.shader;if not d then return end
  local values=S.values("shader",d);if not values then return end
  for k,v in pairs(values) do
   if v~=cfg[k] then G.FUNCS.jfus_cfg_shader();return end
  end
 end
 local proxies=setmetatable({},{__mode="k"})
 local function root(nodes)
  return {n=G.UIT.ROOT,config={align='cm',padding=.08,r=.2,outline=.045,outline_colour={.62,.74,.75,1},colour={0x33/255,0x44/255,0x46/255,1}},nodes=nodes}
 end
 local function toggle(label,key,art)
  return row({create_toggle({label=label,ref_table=cfg,ref_value=key,scale=0.69,w=0,callback=function()save();if art then refresh() end end})})
 end
 local function slot(width,node,align)
  return {n=G.UIT.C,config={align=align or 'cm',minw=width,maxw=width,minh=.36,padding=0},nodes={node}}
 end
 local function message(t,k)
  local w=k=='preview_message' and 3.15 or k=='message' and t~=ui and 6 or nil
  local node={n=G.UIT.T,config={ref_table=t,ref_value=k,maxw=w and w-.08 or 6.3,scale=.26,colour=G.C.WHITE}}
  return row({w and slot(w,node) or node})
 end
 local function panel(title,children,width)
  local nodes={row({text(title,.3,G.C.GOLD or G.C.WHITE)})}
  for _,child in ipairs(children)do nodes[#nodes+1]=child end
  return {n=G.UIT.C,config={align='cm',padding=.075,minw=width or 3.8,r=.14,colour={.10,.16,.17,1}},nodes=nodes}
 end
 local function hint(str)return row({text(str,.245,G.C.WHITE)}) end
 mod.config_tab=function()
  ui.draft=cfg.seed;ui.message='Semilla activa · '..cfg.seed
  return root({
   row({panel('Recetas',{
    row({create_text_input({ref_table=ui,ref_value='draft',max_length=24,w=3.6,h=.52,extended_corpus=false,prompt_text='Semilla'})}),
    row({button('Aplicar','jfus_apply_seed',G.C.GREEN,1.5),button('Generar','jfus_random_seed',G.C.BLUE,1.5)}),
    message(ui,'message'),hint('La semilla define las combinaciones.'),
    row({create_option_cycle({label='Resultados por fusión',options={'1','2','3','4','5'},current_option=cfg.options,opt_callback='jfus_option_count',w=2.6,scale=.68})})
   },4.6),panel('Fusiones',{
    toggle('Incluir otros mods','include_modded'),toggle('Combinar habilidades','ability_mode'),
    toggle('Crear Divinos','divine_mode'),
    hint('Solo se incluyen Divinos aprobados.')
   },4.6)}),
  })
 end
 local styles={'Mezcla (beta)','Rotura','Viscoso (beta)','Dorado (beta)','Cara y fondo (beta)'}
 local help={'Mezcla los dos dibujos con pinceladas.','Separa las piezas con una grieta transparente.','Une las piezas con hilos que se estiran al mover la carta.','Divide la carta con un borde dorado.','Usa la cara de uno y el fondo del otro.'}
 local function style()
  return cfg.split_art==false and 5 or cfg.fluid_art and 3 or cfg.mixed_art and 1 or cfg.torn_art~=false and 2 or 4
 end
 local function describe()
  ui.effect=help[style()]
  ui.visc=style()==3 and 'Viscoso activo' or 'Activa Viscoso en Arte para ver estos ajustes.'
 end
 G.FUNCS.jfus_style=function(args)
  local i=tonumber(args and args.to_key);if not styles[i] then return end
  cfg.split_art=i~=5;cfg.fluid_art=i==3;cfg.mixed_art=i==1;cfg.torn_art=i==2 or i==3 or i==1
  describe();save();refresh(true)
 end
 local function art_tab()
  describe()
  drafts.shader=drafts.shader or S.draft(cfg,'shader')
  local view=preview_builder and preview_builder(drafts.shader)
  local cols={panel('Estilo de fusión',{
   row({create_option_cycle({options=styles,current_option=style(),opt_callback='jfus_style',w=3.55,scale=.75})}),
   message(ui,'effect'),toggle('Caras flotantes','floating_art',true),
   hint('Cuerpo y Cara ajustan cada capa.'),hint('En Fluido puedes ajustar los hilos y el goteo.')
  },5.3)}
  if view then cols[2]=panel('Vista previa',{row({{n=G.UIT.O,config={object=view,align='cm'}}})},3) end
  return root({row(cols)})
 end
 local function numeric(group,title,notes,layer)
  local d=group=='shader' and drafts[group] or nil
  d=d or S.draft(cfg,group);drafts[group]=d
  if group=='shader' and not proxies[d] then proxies[d]=S.slider_proxy(d) end
  local nodes={row({text(title,.35,G.C.GOLD or G.C.WHITE)})}
  if layer=='fluid' then describe();if style()~=3 then nodes[#nodes+1]=message(ui,'visc') end end
  local fields,selected={},{}
  for _,f in ipairs(S.groups[group])do if (group=='chance' and f.key=='legendary_start') or (group~='chance' and (not layer or f.layer==layer)) then selected[#selected+1]=f end end
  for i=1,#selected,2 do
   local cols={}
   for j=i,math.min(i+1,#selected) do
    local f=selected[j];local control
    if group=='shader' and type(create_slider)=='function' then
     -- Native slider controls a position, not the actual effect value.
     -- Show the real mapped number above the bar rather than its position.
     control=create_slider({label='',ref_table=proxies[d],ref_value=f.key,min=f.min or 0,max=f.max,decimal_places=2,w=2.45,h=0.36,text_scale=0.001,label_scale=0.001,colour=G.C.BLUE})
     local title=text(f.label,.24);title.config.maxw=1.72
     local number={n=G.UIT.T,config={ref_table=d,ref_value=f.key,maxw=.88,scale=.24,colour=G.C.WHITE}}
     cols[#cols+1]={n=G.UIT.C,config={align='cm',padding=.045,colour={.1,.16,.17,1},r=.1,minw=2.9},
      nodes={row({slot(1.75,title,'cl'),slot(.92,number,'cr')}),row({control})}}
    else
     control=create_text_input({ref_table=d,ref_value=f.key,max_length=8,w=1.6,h=0.48,extended_corpus=true,prompt_text=(f.min or 0)..'–'..f.max})
     cols[#cols+1]={n=G.UIT.C,config={align='cm',padding=0.045,colour={.1,.16,.17,1},r=.1,minw=2.75},nodes={row({text(f.label,0.27)}),row({control})}}
    end
   end
   fields[#fields+1]=row(cols)
  end
  local preview=group=='shader' and preview_builder and preview_builder(d)
  if preview then
   nodes[#nodes+1]=row({{n=G.UIT.C,config={align='cm',padding=0.02},nodes=fields},
    {n=G.UIT.C,config={align='cm',padding=0.04,minw=3.4},nodes={row({text('Vista previa',0.27,G.C.GREEN)}),row({{n=G.UIT.O,config={object=preview,align='cm'}}}),message(d,'preview_message')}}})
  else for _,field in ipairs(fields)do nodes[#nodes+1]=field end end
  for _,line in ipairs(notes)do nodes[#nodes+1]=row({text(line,0.24)}) end
  if layer then
   local id='jfus_reset_layer_'..layer
   G.FUNCS[id]=function()
    for _,f in ipairs(selected)do d[f.key]=f.default end
    G.FUNCS.jfus_cfg_shader()
   end
   local actions={button('Restablecer sección',id,G.C.BLUE,3)}
   if layer=='fluid' and preview and style()==3 then
    G.FUNCS.jfus_test_pull=function()d.pull_ticks=6 end
    actions[#actions+1]=button('Probar tirón','jfus_test_pull',G.C.GREEN,2.2)
   end
   nodes[#nodes+1]=row(actions)
  else
   nodes[#nodes+1]=row({button('Guardar','jfus_cfg_'..group,G.C.GREEN,1.7),button('Restablecer','jfus_reset_'..group,G.C.BLUE,2)})
  end
  nodes[#nodes+1]=message(d,'message')
  return root(nodes)
 end
 for _,group in ipairs({'chance','shader'}) do
  local g=group
  local function apply(reset)
   local d=drafts[g];if not d then return end
   if g=='chance' then
    local value=reset and '5' or d.legendary_start
    local fresh=S.draft(cfg,g);fresh.legendary_start=value
    local ok,msg=S.apply(cfg,g,fresh,false)
    if ok then d.legendary_start=fresh.legendary_start;save() end
    d.message=msg;return
   end
   local ok,msg=S.apply(cfg,g,d,reset);d.message=msg;if ok then save();if g=='shader' then refresh(true)end end
  end
  G.FUNCS['jfus_cfg_'..g]=function()apply(false)end
  G.FUNCS['jfus_reset_'..g]=function()apply(true)end
 end
 local function show_rate()
  local m=S.difficulty(cfg)
  ui.rate=tostring(m.rate)
  local growth=m.rate^3
  ui.growth='Activo ×'..ui.rate..'  ·  Tras 3 victorias '..(growth<math.huge and string.format('×%.5g',growth) or 'fuera del rango nativo')
  ui.payout=m.key=='hard' and 'Difícil mantiene el premio original.' or 'Dinero extra hasta +$10 por ciega.'
 end
 G.FUNCS.jfus_set_rate=function()
  local rate=S.custom_rate(ui.rate)
  if not rate then ui.growth='Escribe un número finito de 1 o más.';return end
  cfg.custom_rate=rate;S.set_difficulty(cfg,'custom');save();show_rate()
 end
 G.FUNCS.jfus_difficulty_mode=function(args)
  local index=tonumber(args and args.to_key);local mode=index and S.difficulty_modes[index]
  if not mode then for _,m in ipairs(S.difficulty_modes)do if args and (args.to_val==m.label or args.to_val==m.key) then mode=m;break end end end
  if mode and S.set_difficulty(cfg,mode.key) then save();show_rate() end
 end
 local function difficulty_tab()
  show_rate()
  local buttons={}
  for i,m in ipairs(S.difficulty_modes)do
   local idx=i;local id='jfus_preset_'..i
   G.FUNCS[id]=function()G.FUNCS.jfus_difficulty_mode({to_key=idx})end
   local b=button(({'×1','×1,5','×2','×2,5'})[i],id,G.C.BLUE,1.25)
   buttons[i]=b
  end
  return root({
   row({panel('Dificultad por victoria',{
    hint('Sin aumento    ·    Fácil    ·    Normal    ·    Difícil'),row(buttons),
    row({text('Personalizada ×',.29),create_text_input({ref_table=ui,ref_value='rate',max_length=23,w=2.65,h=.5,extended_corpus=true,prompt_text='Ej. 3,5'}),button('Aplicar','jfus_set_rate',G.C.GREEN,1.55)}),
    message(ui,'growth'),hint('El factor se acumula. La baraja divina conserva su ×2.')
   },8.4)}),
   row({panel('Reglas de partida',{toggle('Cuatro ciegas por apuesta','long_run'),toggle('Aumentar dinero de las ciegas','blind_money_growth'),message(ui,'payout')},8.4)}),
   hint('Los cambios se aplican al iniciar una partida nueva.')
  })
 end
 mod.extra_tabs=function()return {
  {label='Arte',tab_definition_function=art_tab},
  {label='Cuerpo',tab_definition_function=function()return numeric('shader','Cuerpo de la carta',{'El ángulo y la posición mueven el corte. Separación abre la grieta.'},'background')end},
  {label='Cara',tab_definition_function=function()return numeric('shader','Cara flotante',{'Activa Caras flotantes en Arte. Requiere una carta con dos capas.'},'face')end},
  {label='Azar',tab_definition_function=function()return numeric('chance','Legendarios',{'Probabilidad inicial por comodín de tienda o sobre. De 0 a 100 %.','La baraja divina conserva su propio porcentaje inicial.'})end},
  {label='Partida',tab_definition_function=difficulty_tab},
  {label='Fluido',tab_definition_function=function()return numeric('shader','Viscosidad (beta)',{'Adhesión une los bordes. Elasticidad los estira al arrastrar.'},'fluid')end}
 }end
 return update_shader
end
