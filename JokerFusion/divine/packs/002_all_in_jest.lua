-- Optional ingredients. The recipe only becomes available when exact centers exist.
return function(H)
local C,T,Y,P='j_caino','j_triboulet','j_yorick','j_perkeo'
local A,D='j_aij_antonio','j_aij_dongfang'
local function r(id,a,b,name,desc,state,fn) return {id=id,a=a,b=b,name=name,desc=desc,state=state,calculate=fn} end
return {
r('legado_sangre',C,A,'Legado de sangre',{'Al destruir una carta, las cartas restantes','de su rango ganan X0.25 Multi permanente.','Las figuras otorgan el doble.'},{},function(s,c)
 if H.removed(c) then for _,v in ipairs(c.removed or {}) do local rank=H.rank(v); if rank then H.buff_rank(rank,H.face(v) and 0.5 or 0.25) end end end
end),
r('linaje_eterno',T,A,'Linaje eterno',{'Cada rey o reina puntuado aumenta en X0.05','el Multi permanente de todos los reyes','y reinas de la baraja.'},{},function(s,c)
 if H.played(c) and H.royal(c.other_card) then H.buff_rank(13,0.05); H.buff_rank(12,0.05) end
end),
r('ascendencia',A,A,'Antonio - Ascendencia',{'Cada carta puntuada aumenta en X0.05','el Multi permanente de todas las cartas','de su mismo rango.'},{p1_gain=.05},function(s,c)
 if H.played(c) then local n=H.rank(c.other_card); if n then H.buff_rank(n,s.p1_gain or .05) end end
end),
r('astronomia_infinita',P,D,'Astronomia infinita',{'Al usar un Planeta no Negativo: #1# de crear otro Planeta Negativo.','Cada 10 Planetas usados aumenta en 0,1 la probabilidad (máx. 1).'},{x=50,y=0},function(s,c,card)
 if c.using_consumeable and not c.blueprint and H.is_planet(c.consumeable) then
  if not (c.consumeable.edition and c.consumeable.edition.negative) then
   local numerator=(s.x or 50)/50
   local success
   if SMODS and type(SMODS.pseudorandom_probability)=='function' then
    success=SMODS.pseudorandom_probability(card,'jfus_astronomia',numerator,2,'jfus_astronomia_infinita')
   else
    local normal=G and G.GAME and G.GAME.probabilities and G.GAME.probabilities.normal or 1
    success=H.random('astronomia')<normal*numerator/2
   end
   if success then H.other_planet(card,H.consumable_key(c.consumeable)) end
  end
  s.y=s.y+1; if s.y>=10 then s.y=0; s.x=math.min(100,s.x+10) end
 end
end),
r('expansion_cosmica',D,D,'Dongfang - Expansion cosmica',{'Al usar un Planeta que sube una mano','otorga #1# niveles adicionales.','Cada 10 usos aumenta el bonus en 1.'},{x=3,y=0},function(s,c)
 if c.using_consumeable and not c.blueprint and H.is_planet(c.consumeable) then
  if H.level_planet(c.consumeable,s.x) then s.y=s.y+1; if s.y>=10 then s.y=0; s.x=s.x+1 end end
 end
end),
}
end
