-- Register only relevant native side tooltips. Localization lives in default.lua.
return function(Financial)
 local M={}
 function M.keys(def,lines)
  local text=table.concat(lines,' '):gsub('{[^}]*}',''):lower():gsub('%s+',' ')
  local out={};local function add(k)out[#out+1]=k end
  if text:find('patrimonio',1,true) then add(def.id=='pengelding_fortunato' and 'jfus_patrimonio_piedra' or 'jfus_patrimonio') end
  if text:find('deuda',1,true) then add('jfus_deuda') end
  if text:find('rareza distinta',1,true) or text:find('rarezas distintas',1,true) or text:find('rareza diferente',1,true) or text:find('rarezas diferentes',1,true) or text:find('distintas rarezas',1,true) then add('jfus_rarezas') end
  if text:find('etiqueta externa',1,true) or text:find('etiquetas externas',1,true) or text:find('etiqueta estándar externa',1,true) or text:find('etiquetas estándar externas',1,true) then add('jfus_etiqueta_externa') end
  if text:find('etiqueta estándar',1,true) or text:find('etiquetas estándar',1,true) then add('jfus_etiqueta_estandar') end
  if text:find('espectral',1,true) and (text:find('no secreta',1,true) or text:find('no secretas',1,true)) then add('jfus_espectral_visible') end
  if (def.a=='j_aij_martellino' or def.b=='j_aij_martellino') and text:find('deseo',1,true) then add('jfus_deseo') end
  if text:find('carga de rareza',1,true) or text:find('cargas de rareza',1,true) or text:find('carga de su rareza',1,true) or text:find('cargas de su rareza',1,true) then add('jfus_carga_rareza') end
  if def.id:match('^lavatch_') or text:find('palo original',1,true) then add('jfus_palo_original') end
  return out
 end
 function M.enqueue(info,keys,display)
  if type(info)~='table' then return end
  local other=G and G.localization and G.localization.descriptions and G.localization.descriptions.Other
  if not other then return end
  local seen={};for _,v in ipairs(info)do if type(v)=='table' then seen[v.key or '']=true end end
  for _,k in ipairs(keys)do if not seen[k] and other[k] then
   local vars={};if k=='jfus_deuda' then vars[1]=display(Financial.debt()) elseif k=='jfus_patrimonio' or k=='jfus_patrimonio_piedra' then vars[1]=display(Financial.sale()) end
   info[#info+1]={set='Other',key=k,vars=vars};seen[k]=true
  end end
 end
 return M
end
