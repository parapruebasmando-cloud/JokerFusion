-- Presentation only: preserve every placeholder, every effect and existing style
-- except resource colours and boss highlights. Work on balanced localization spans.
return function()
 local M={power="purple"}
 local function decode(line)
  local plain,styles,groups={}, {}, {};local i,g=1,0;local style=''
  while i<=#line do
   local tag=line:sub(i):match('^%{([^}]*)%}')
   if tag~=nil then style=tag;g=g+1;i=i+#tag+2
   else plain[#plain+1]=line:sub(i,i);styles[#plain]=style;groups[#plain]=g;i=i+1 end
  end
  return table.concat(plain),styles,groups
 end
 local function encode(s,styles,groups,a,b)
  local out={};local i=a or 1;b=b or #s
  while i<=b do
   local j=i;local st=styles[i] or ''
   while j<b and styles[j+1]==st and groups[j+1]==groups[i] do j=j+1 end
   local txt=s:sub(i,j);out[#out+1]=st~='' and ('{'..st..'}'..txt..'{}') or txt;i=j+1
  end
  return table.concat(out)
 end
 local function paint(styles,groups,a,b,style)
  for i=a,b do styles[i]=style;groups[i]=-a end
 end
 local function plain(line)return (line:gsub('{[^}]*}',''))end
 local function colour(lines)
  local line=table.concat(lines,"\n")
  local s,styles,groups=decode(line);local low=s:lower()
  -- Exact words only: no accidental highlighting inside other words or tags.
  local cursor=1
  while true do
   local a,b=low:find('%f[%a]jefes?%f[%A]',cursor);if not a then break end
   local prefix=low:sub(1,a-1);local x=prefix:find('ciegas?%s+$');if x then a=x end
   paint(styles,groups,a,b,'X:black,C:mult');cursor=b+1
  end
  -- Resource amounts, not poker-hand levels, cards held, or played-hand counters.
  for _,spec in ipairs({{'tamaño de mano','C:money',true},{'manos?','C:blue',false},{'descartes?','C:red',false}}) do
   cursor=1
   while true do
    local a,b=low:find('%f[%a]'..spec[1]..'%f[%A]',cursor);if not a then break end
    cursor=b+1
    local before=low:sub(1,a-1);local after=low:sub(b+1)
    local na,nb=before:find('[+-]?#%d+#%s+$');if not na then na,nb=before:find('[+-]?%d+[,.]?%d*%s+$')end
    if not na then na,nb=before:find('[+-]?#%d+#%s+al%s+$')end
    if not na then na,nb=before:find('[+-]?#%d+#%s+los%s+$')end
    if not na then na,nb=before:find('[+-]?%d+[,.]?%d*%s+los%s+$')end
    if not na then na,nb=before:find('[+-]?%d+[,.]?%d*%s+al%s+$')end
    local prior=na and before:sub(1,na-1) or before
    local immediate=prior:match('([^.;:]+)$') or prior
    local amount=na and before:sub(na,nb) or ''
    local count=after:match('^%s+jugad') or after:match('^%s+usad') or after:match('^%s+de póker') or after:match('^%s+con ') or immediate:match('cada%s*$') or immediate:match('por cada%s*$')
    local grant=spec[3] or amount:match('^[+-]') or amount:match('^#') or after:match('^%s+por ronda') or after:match('^%s+inicial') or after:match('^%s+extra') or after:match('^%s+disponible') or immediate:match('recupera[nr]?%s*$') or immediate:match('otorga[nr]?%s*$') or immediate:match('concede[nr]?%s*$') or immediate:match('da[nr]?%s*$') or immediate:match('gana[nr]?%s*$') or immediate:match('añade[nr]?%s*$') or immediate:match('pierde[nr]?%s*$') or immediate:match('suma[nr]?%s*$') or immediate:match('resta[nr]?%s*$') or immediate:match('aumenta[nr]?%s+en%s*$') or immediate:match('reduce[nr]?%s+en%s*$') or immediate:match('recupera[nr]?%s+hasta%s*$') or immediate:match('gana[nr]?%s+hasta%s*$')
    if (grant or (spec[1]=='manos?' and after:match('^%s+jugad'))) and (not count or (spec[1]=='manos?' and after:match('^%s+jugad'))) and (na or spec[3] or after:match('^%s+inicial') or after:match('^%s+disponible')) then
     -- Keep the connecting word 'al' uncoloured if present.
     if na then local stop=nb;while stop>=na and before:sub(stop,stop):match('%s')do stop=stop-1 end;if before:sub(stop-1,stop)=='al'then stop=stop-3 elseif before:sub(stop-2,stop)=='los'then stop=stop-4 end;while stop>=na and before:sub(stop,stop):match('%s')do stop=stop-1 end;paint(styles,groups,na,stop,spec[2])end
     paint(styles,groups,a,b,spec[2])
    end
   end
  end
  -- Counts of cards in hand are yellow; discarded cards are red.
  for _,spec in ipairs({{'cartas? en mano','C:money'},{'cartas? en la mano','C:money'},{'cartas? que tengas en la mano','C:money'},{'cartas? descartadas?','C:red'},{'manos? jugadas?','C:blue'}})do
   cursor=1
   while true do
    local a,b=low:find('%f[%a]'..spec[1]..'%f[%A]',cursor);if not a then break end;cursor=b+1
    local before=low:sub(1,a-1);local n,e=before:find('[+-]?#%d+#%s+$');if not n then n,e=before:find('[+-]?%d+[,.]?%d*%s+$')end
    if n then paint(styles,groups,n,b,spec[2])end
   end
  end
  -- Explicit power labels only; never change the background of XMulti.
  cursor=1
  while cursor<=#s do
   local stop=cursor;while stop<#s and groups[stop+1]==groups[cursor]do stop=stop+1 end
   local body=s:sub(cursor,stop);local st=styles[cursor] or ''
   if body:match('^%s*%^') and (st:find('X:mult',1,true) or st=='C:attention' or st=='C:mult') then
    local a,b=body:find('%^#%d+#');if not a then a,b=body:find('%^%d+[,.]?%d*')end
    if a then paint(styles,groups,cursor+a-1,cursor+b-1,'X:'..M.power..',C:white')end
   end
   cursor=stop+1
  end
  local out={};local start=1
  while true do local at=s:find("\n",start,true);if not at then out[#out+1]=encode(s,styles,groups,start,#s);break end;out[#out+1]=encode(s,styles,groups,start,at-1);start=at+1 end
  return out
 end
 local function start_growth(s)
  return s:match('^Cada%s') or s:match('^Al%s') or s:match('^Tras%s') or s:match('^Cuando%s') or s:match('^Después%s') or s:match('^Por cada%s') or s:match('^Gana%s') or s:match('^Aumenta%s') or s:match('^Se destruye%s') or s:match('^Los jefes%s') or s:match('^Los Jefes%s')
 end
 local function growth(s)
  s=s:lower();return s:find('aumenta',1,true) or s:find('incrementa',1,true) or s:find('suma',1,true) or s:find('añade',1,true) or s:find('duplica',1,true) or s:find('multiplica',1,true) or s:find('gana',1,true) or s:find('reduce',1,true) or s:find('permanente',1,true) or s:find('mejora',1,true) or s:find('sube',1,true) or s:find('recupera',1,true) or s:find('requieren',1,true) or s:find('se destruye',1,true) or s:find('adicional',1,true) or s:find('bonificación',1,true)
 end
 local function closed(s)
  local base=s:gsub('%s*%(%s*#%d+#%s*%)%s*$','');return base:match('%.%s*$') and not base:match('máx%.%s*$') and not base:match('mín%.%s*$')
 end
 local function split_line(line)
  local s,st,g=decode(line);local out={};local start=1;local search=1
  while true do
   local a,b=s:find('%.%s+',search);if not a then break end
   if start_growth(s:sub(b+1)) and not s:sub(1,a):match('máx%.$') and not s:sub(1,a):match('mín%.$') then
    out[#out+1]=encode(s,st,g,start,a);start=b+1
   end
   search=b+1
  end
  out[#out+1]=encode(s,st,g,start,#s);return out
 end
 -- Count visible characters, not bytes or localization control tags. Reserve
 -- space for variable substitutions, which can contain formatted large numbers.
 local function width(s)
  s=s:gsub('#%d+#','00000000')
  local n=0;for _ in s:gmatch('[^\128-\191]')do n=n+1 end;return n
 end
 function M.wrap(line,max)
  max=max or 39
  local s,styles,groups=decode(line);local out={}
  local start,last=nil,nil
  for x,word,y in s:gmatch('()(%S+)()')do
   local stop=y-1
   if start and width(s:sub(start,stop))>max then
    out[#out+1]=encode(s,styles,groups,start,last);start=x
   elseif not start then start=x end
   last=stop
  end
  if start then out[#out+1]=encode(s,styles,groups,start,last)end
  return out
 end
 M.width=width
 function M.explicit(text)
  local out,block={},{};for _,l in ipairs(text)do if l==""then if #block>0 then out[#out+1]=block;block={}end else for _,part in ipairs(M.wrap(l))do block[#block+1]=part end end end;if #block>0 then out[#out+1]=block end;return #out==1 and out[1]or out
 end
 function M.apply(text)
  local authored=type(text[1])=='table' and text or {text};local out={}
  for _,existing in ipairs(authored)do
   local lines={};for _,l in ipairs(existing)do for _,part in ipairs(split_line(l))do lines[#lines+1]=part end end
   local block={};local added=0
   local function finish()if #block>0 then out[#out+1]=block;block={}end end
   for i,l in ipairs(lines)do
    local v=plain(l);local prev=block[#block] and plain(block[#block]) or ''
    local caption=l:find('C:inactive,s:0.85',1,true)
    -- Keep counters/current values, wrapped lines and qualifiers with their clauses.
    if not caption and #block>0 and added<2 and closed(prev) and start_growth(v) then
     local clause=v;for j=i+1,math.min(#lines,i+3)do if closed(clause) or start_growth(plain(lines[j])) then break end;clause=clause..' '..plain(lines[j])end
     if growth(clause) then finish();added=added+1 end
    end
    if l=='' or v:match('^%s*$') then if #block>0 then finish()end
    elseif caption then block[#block+1]=l
    else block[#block+1]=l end
   end
   finish()
  end
  if #out>1 and #out[#out]==1 and out[#out][1]:find('C:inactive,s:0.85',1,true)then local cap=table.remove(out);table.insert(out[#out],cap[1])end
  -- Combine two closely related growth clauses for the exceptionally long dual family.
  while #out>5 do local tail=table.remove(out,#out-1);local dst=out[#out-1];for _,l in ipairs(tail)do dst[#dst+1]=l end end
  for i,b in ipairs(out)do local compact={};for _,l in ipairs(colour(b))do for _,part in ipairs(M.wrap(l))do compact[#compact+1]=part end end;out[i]=compact end
  return #out==1 and out[1] or out
 end
 return M
end
