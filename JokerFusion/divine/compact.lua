-- Fixed localization templates: all variables are populated per card on hover.
-- No mutation of localization tables, saved state or gameplay effects.
return function(load,Live,clone)
 local M={};local data=load('divine/compact_data.lua')()
 local function key(row)
  local step=row.value:match('^%d[%d,.]*/([%d,.]+)')
  return step and row.label..'|'..step or row.label
 end
 local function short(row)
  local v=row.value
  local n,step=v:match('^(%d[%d,.]*)/([%d,.]+)')
  if n then return n..'/'..step end
  return v
 end
 function M.compile(def,original)
  local d=data[def.id];local lines=clone(d and d.lines or original);local bindings,used={},{}
  if d then for _,k in ipairs(d.used)do used[k]=true end end
  -- One current amount next to the first mention of wealth; Fort Knox already
  -- displays its recipe-specific adjusted amount, not just ordinary wealth.
  if def.id:match('^pengelding_') and def.id~='pengelding_fortunato' then
   local found=false
   for i,l in ipairs(lines)do if not found then
    local start=1
    while true do
     local a,b=l:find('patrimonio',start,true);if not a then break end
     local _,at=l:sub(1,a-1):gsub('@','')
     if at%2==0 then
      local tail=l:sub(b+1);local add=' ({C:money}@Patrimonio@{})'
      if tail:sub(1,2)=='{}' then lines[i]=l:sub(1,b+2)..add..tail:sub(3)
      else lines[i]=l:sub(1,a-1)..'{C:money}patrimonio{}'..add..tail end
      found=true;used['Patrimonio']=true;break
     end
     start=b+1
    end
   end end
  elseif def.id=='pengelding_fortunato' then used['Patrimonio']=true end
  for i,l in ipairs(lines)do lines[i]=l:gsub('@([^@]+)@',function(k)bindings[#bindings+1]=k;if not d or def.id:match('^martellino_') then used[k]=true end;return '#'..(#bindings+3)..'#'end) end
  return lines,bindings,used
 end
 function M.values(def,card,bindings,used,vars)
  local ok,rows=pcall(Live.rows,def,card);if not ok then rows={}end
  local map={};for _,r in ipairs(rows)do map[key(r)]=short(r)end
  for i,k in ipairs(bindings)do vars[i+3]=map[k] or '—' end
  local rest={};local seen={}
  for _,r in ipairs(rows)do
   local k=key(r);if not used[k] and (not seen[k] or r.label=='' or r.label=='Por rango') then
    seen[k]=true;rest[#rest+1]={label=r.label,value=short(r),colour=r.colour}
   end
  end
  return vars,rest
 end
 function M.footer(rows)
  if #rows==0 or not(G and G.UIT and G.C and G.C.UI)then return end
  local color={chips=G.C.CHIPS or G.C.BLUE,mult=G.C.MULT or G.C.RED,money=G.C.MONEY or G.C.GOLD,attention=G.C.ORANGE or G.C.GOLD};local dark=G.C.UI.TEXT_DARK or G.C.BLACK
  local function width(t)local n=0;for _ in t:gmatch('[^\128-\191]')do n=n+1 end;return n end
  local function tx(t,c)return {n=G.UIT.T,config={text=t,colour=c or dark,scale=.23*math.min(1,36/math.max(1,width(t))),shadow=false}}end
  local function wrap(t)
   local lines,line={},'';for word in t:gmatch('%S+')do
    local nextline=line=='' and word or line..' '..word
    if line~='' and width(nextline)>36 then lines[#lines+1]=line;line=word else line=nextline end
   end;if line~='' then lines[#lines+1]=line end;return lines
  end
  local nodes={}
  for _,r in ipairs(rows)do
   local label=r.label:gsub(' actuales$',''):gsub(' actual$',''):gsub('Factor','Multiplicador'):gsub('Puntuaciones','Anotaciones'):gsub('Puntuación','Anotación'):gsub('retenidas','cartas en la mano'):gsub('retenida','carta en la mano'):gsub('retenidos','en la mano'):gsub('retenido','en la mano')
   local resource=label:lower();local value_colour=color[r.colour]
   if resource:match('^manos por ronda') or resource:match('^manos ganadas') or resource:match('^manos sobrantes') then value_colour=G.C.BLUE or G.C.CHIPS
   elseif resource:match('^tamaño de mano') then value_colour=G.C.MONEY or G.C.GOLD
   elseif resource:match('^descartes por ronda') or resource:match('^descartes ganados') or resource:match('^descartes disponibles') then value_colour=G.C.RED or G.C.MULT end
   local label_node=tx(label~='' and label..' ' or '')
   if resource:find('%f[%a]jefes?%f[%A]')then label_node={n=G.UIT.C,config={align='cm',colour=G.C.BLACK,r=.04,padding=.012},nodes={tx(label,G.C.RED or G.C.MULT)}}end
   local vc=r.value:match('^%-%$') and (G.C.RED or G.C.MULT) or value_colour
   if width(label..' '..r.value)<=36 then
    nodes[#nodes+1]={n=G.UIT.R,config={align='cm',padding=.006},nodes={label_node,tx(r.value,vc)}}
   else
    for _,part in ipairs(wrap(label))do
     local ln=tx(part);if part:lower():find('%f[%a]jefes?%f[%A]')then ln={n=G.UIT.C,config={align='cm',colour=G.C.BLACK,r=.04,padding=.012},nodes={tx(part,G.C.RED or G.C.MULT)}}end
     nodes[#nodes+1]={n=G.UIT.R,config={align='cm',padding=.006},nodes={ln}}
    end
    for _,part in ipairs(wrap(r.value))do nodes[#nodes+1]={n=G.UIT.R,config={align='cm',padding=.006},nodes={tx(part,vc)}}end
   end
  end
  return {{n=G.UIT.R,config={align='cm',padding=.012},nodes={{n=G.UIT.C,config={align='cm',padding=.012,colour=G.C.CLEAR},nodes=nodes}}}}
 end
 return M
end
