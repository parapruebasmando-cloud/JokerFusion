-- User settings are expressed in percent; runtime snapshots are made on load.
local M={}
M.difficulty_modes={
 {key='baby',label='Modo para bebés',rate=1},
 {key='easy',label='Fácil · x1.5',rate=1.5},
 {key='normal',label='Normal · x2',rate=2},
 {key='hard',label='Difícil · x2.5',rate=2.5},
}
function M.custom_rate(value)
 local v=tonumber((tostring(value):gsub(',','.')))
 if v and v>=1 and v<math.huge then return v end
end
function M.difficulty(cfg)
 if cfg.difficulty_mode=='custom' then
  local r=M.custom_rate(cfg.custom_rate)
  if r then return {key='custom',rate=r,label='Personalizada'},5 end
 end
 for i,m in ipairs(M.difficulty_modes)do if cfg.difficulty_mode==m.key then return m,i end end
 return M.difficulty_modes[2],2
end
function M.set_difficulty(cfg,key)
 if key=='custom' and M.custom_rate(cfg.custom_rate) then
  cfg.difficulty_mode=key;cfg.long_run_rate=M.custom_rate(cfg.custom_rate);return true
 end
 for _,m in ipairs(M.difficulty_modes)do if m.key==key then cfg.difficulty_mode=m.key;cfg.long_run_rate=m.rate;return true end end
 return false
end
M.groups={
 chance={{key='legendary_start',label='Probabilidad inicial (%)',default=5,max=100},{key='legendary_deck_start',label='Inicial baraja divina (%)',default=10,max=100},{key='legendary_gain',label='Por ciega ganada (pp)',default=1,max=100}},
 difficulty={},
 shader={}
}
-- Separate native controls for each visible sprite layer. Percentages may
-- be exaggerated on purpose, but remain finite for GLSL and safe saves.
local function field(key,label,default,max,min,layer)
 M.groups.shader[#M.groups.shader+1]={key=key,label=label,default=default,max=max,min=min or 0,layer=layer}
end
for _,layer in ipairs({'background','face'})do
 local face=layer=='face';local function f(k,label,d,max,min)field(k,label,d,max,min,layer)end
 f('mix_'..layer,'Intensidad (%)',face and 32 or 100,1000)
 f('angle_'..layer,'Ángulo (°)',25.64,360)
 f('position_'..layer,'Posición (%)',50,150,-50)
 f(face and 'mix_feather_face' or 'mix_feather','Suavidad (%)',100,1000)
 f('width_'..layer,'Anchura (%)',100,1000)
 f('wave_'..layer,'Ondulación (%)',100,1000)
 f('brush_'..layer,'Pinceladas (%)',100,1000)
 f('tear_'..layer,'Separación (%)',face and 22 or 100,1000)
end
field('fluid_gap','Abertura',100,200,0,'fluid')
field('fluid_bond','Adhesión',100,400,0,'fluid')
field('fluid_sag','Goteo',100,250,0,'fluid')
field('fluid_gloss','Brillo',80,200,0,'fluid')
field('fluid_count','Filamentos',6,16,1,'fluid')
field('fluid_blend','Mezcla',100,300,0,'fluid')
field('fluid_drag','Elasticidad',100,200,0,'fluid')
local preset={background={0,0,52.22,284.76,172.91,153.78,229.4,179.87},
 face={32,0,49.88,100,721.98,145.94,32.4,83.55}}
for i,f in ipairs(M.groups.shader)do
 if preset[f.layer] then f.default=preset[f.layer][(i-1)%8+1] end
end
local function number(v)
 if type(v)=='string' then v=tonumber((v:gsub(',','.'))) end
 if type(v)~='number' or v~=v or v==math.huge or v==-math.huge then return nil end
 return v
end
-- Cubic response for large nonnegative effect ranges; angles and positions
-- are spatial coordinates and deliberately remain linear.
function M.slider_position(f,value)
 local n=number(value) or f.default
 if f.max==1000 and f.min==0 then return 1000*(math.max(0,math.min(1000,n))/1000)^(1/3) end
 return math.max(f.min,math.min(f.max,n))
end
function M.slider_value(f,position)
 local n=number(position);if not n then return nil end
 n=math.max(f.min,math.min(f.max,n))
 if f.max==1000 and f.min==0 then n=1000*(n/1000)^3 end
 return math.floor(n*100+0.5)/100
end
function M.slider_proxy(draft)
 local fields={};for _,f in ipairs(M.groups.shader)do fields[f.key]=f end
 -- Keep the thumb independent of rounded shader values, especially at
 -- the bottom of a cubic slider where many positions map to 0.00.
 local raw,mapped={},{}
 return setmetatable({}, {
  __index=function(_,k)
   local f=fields[k];if not f then return end
   if raw[k] and mapped[k]==draft[k] then return raw[k] end
   raw[k],mapped[k]=nil,nil
   return M.slider_position(f,draft[k])
  end,
  __newindex=function(_,k,v)
   local f=fields[k];local pos=number(v)
   if f and pos then
    raw[k]=math.max(f.min,math.min(f.max,pos))
    mapped[k]=M.slider_value(f,raw[k]);draft[k]=mapped[k]
   end
  end})
end
function M.normalize(cfg)
 cfg.developer_mode=nil
 cfg.god_mode=nil
 cfg.reworks_only=true
 if cfg.difficulty_mode==nil then
  cfg.difficulty_mode=cfg.long_run==false and 'baby' or 'easy'
 end
 local m=M.difficulty(cfg);M.set_difficulty(cfg,m.key)
 if cfg.long_run==nil then cfg.long_run=true end
 if cfg.blind_money_growth==nil then cfg.blind_money_growth=true end
 if cfg.mix_feather_face==nil then cfg.mix_feather_face=cfg.mix_feather end
 for _,group in pairs(M.groups) do for _,f in ipairs(group) do
  local n=number(cfg[f.key]);cfg[f.key]=n and math.max(f.min or 0,math.min(f.max,n)) or f.default
 end end
 return cfg
end
function M.snapshot(cfg)
 local result={custom_rate=cfg.custom_rate,long_run=cfg.long_run,difficulty_mode=cfg.difficulty_mode,blind_money_growth=cfg.blind_money_growth};for _,group in pairs(M.groups) do for _,f in ipairs(group) do result[f.key]=cfg[f.key] end end
 return M.normalize(result)
end
function M.draft(cfg,group)
 local d={message=group=='shader' and 'Guardado automático al mover los controles.' or group=='difficulty' and 'Se aplica al comenzar una nueva partida.' or 'Reinicia Balatro para aplicar los cambios.'}
 for _,f in ipairs(M.groups[group])do d[f.key]=group=='shader' and cfg[f.key] or tostring(cfg[f.key]) end
 return d
end
function M.values(group,d,reset)
 local values={}
 for _,f in ipairs(M.groups[group])do
  local n=reset and f.default or number(d[f.key])
  if not n or n<(f.min or 0) or n>f.max then return nil,'Valor fuera de rango: '..(f.min or 0)..'–'..f.max end
  values[f.key]=n
 end
 return values
end
function M.apply(cfg,group,d,reset)
 local values,msg=M.values(group,d,reset);if not values then return false,msg end
 for k,v in pairs(values)do cfg[k]=v;d[k]=group=='shader' and v or tostring(v) end
 if group=='difficulty' and reset then cfg.long_run=true;cfg.blind_money_growth=true;M.set_difficulty(cfg,'easy') end
 return true,group=='shader' and 'Guardado. Aplicado al arte.' or group=='difficulty' and 'Guardado. Se aplica en la próxima partida.' or 'Guardado. Reinicia Balatro.'
end
return M
