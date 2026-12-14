-- Native Steamodded multi-box localization. Keep flat templates for the existing
-- compiler/tooltip glossary, then group only the reviewed recipe families.
return function()
 local M={}
 function M.target(d)
  return d.dong_spec or d.a=='j_aij_bogdonoff' or d.b=='j_aij_bogdonoff'
 end
 function M.blocks(lines,d)
  if not M.target(d)then return lines end
  local blocks,block={},{}
  local function finish()if #block>0 then blocks[#blocks+1]=block;block={}end end
  for i,line in ipairs(lines)do
   if line==''then finish()
   else
    block[#block+1]=line
    if not d.dong_spec and i<#lines-1 then
     local plain=line:gsub('{[^}]*}','')
     if plain:match('%.%s*$') and not plain:match('máx%.%s*$') and not plain:match('mín%.%s*$') then finish() end
    end
   end
  end
  finish()
  -- Never leave the ingredient caption in a separate empty-looking box.
  if #blocks>1 and #blocks[#blocks]==1 and blocks[#blocks][1]:find('C:inactive,s:0.85',1,true)then
   local last=table.remove(blocks);table.insert(blocks[#blocks],last[1])
  end
  -- Avoid a stack of tiny boxes. Keep the first two independent sections;
  -- group subsequent connected details in the third.
  while #blocks>3 do local tail=table.remove(blocks,4);for _,line in ipairs(tail)do blocks[3][#blocks[3]+1]=line end end
  if #blocks==1 then return blocks[1] end
  return blocks
 end
 function M.dong_lines(lines)
  for i,line in ipairs(lines)do
   lines[i]=line:gsub('@Activaciones@','#9#'):gsub('@Usos@','#10#'):gsub('@Manos jugadas@','#11#')
  end
  return lines
 end
 function M.dong_rows(d,rows,vals,base)
  local out={};local partner=d.dong_partner;local family=d.dong_family
  for _,r in ipairs(rows)do
   local k=r.label
   if k=='Reactivaciones de Planeta'then
    if vals[2]~=base[4]then out[#out+1]={label='Próximo Planeta (activaciones)',value=tostring(vals[2]),colour='attention'}end
   elseif k=='Potenciación'then
    if partner~='bogdonoff' and vals[3]~=base[5]then out[#out+1]={label='Bonificación con condiciones',value=tostring(vals[3])..'%',colour='attention'}end
   elseif (family=='f' and (partner=='dongfang' or partner=='perkeo') and k=='Activaciones') or (family=='both' and k=='Activaciones') or (family=='f' and partner=='perkeo' and (k=='Planetas usados' or k=='Probabilidad de copia')) or (family=='t' and partner=='dongtong' and k=='Manos jugadas') or (partner=='bogdonoff' and k=='Límite de deuda') or ((family=='both' or family=='t' and (partner=='yorick' or partner=='borra' or partner=='cairoli')) and k=='Ganancia por meta') or (partner=='taillefer' and k=='Jefes restantes') or (family=='t' and partner=='dacosta' and k=='Refuerzo adicional') or (family=='t' and partner=='eulenspiegel' and k=='Dificultad de jefe')then
    -- Already shown in the main text.
   else out[#out+1]=r end
  end
  return out
 end
 return M
end
