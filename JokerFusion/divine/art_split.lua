-- Runtime-only diagonal composite. One texture per visible recipe, never
-- create a texture per registered center or modify the ingredient atlases.
return function(atlas,valid,log,settings)
 local M={}
 settings=settings or {}
 local cache=setmetatable({},{__mode='v'})
 local recent,order={},{}
 local shaders,mesh={},nil
 local failed={}
 local common=[[
 extern Image a_base; extern Image a_face;
 extern Image b_base; extern Image b_face;
 extern vec4 a_rect; extern vec4 af_rect;
 extern vec4 b_rect; extern vec4 bf_rect;
 extern number a_layer; extern number b_layer;
 extern number pixel_width;
 // 0: flattened legacy; 1: card stock; 2: floating soul art.
 extern number layer_mode;
 extern vec2 jfus_geo_body; extern vec2 jfus_geo_face;
 extern vec4 jfus_mix_body; extern vec4 jfus_mix_face;
 extern vec2 jfus_extra_body; extern vec2 jfus_extra_face;
 vec2 geometry(vec2 uv) {
   vec2 geo=layer_mode>1.5 ? jfus_geo_face : jfus_geo_body;
   vec2 p=uv-vec2(0.5); number c=cos(geo.x); number s=sin(geo.x);
   return vec2(c*p.x+s*p.y,-s*p.x+c*p.y)+vec2(0.5-geo.y,0.5);
 }

 vec4 combine(vec4 base, vec4 face, number enabled) {
   face.a *= enabled;
   number alpha=face.a+base.a*(1.0-face.a);
   vec3 rgb=(face.rgb*face.a+base.rgb*base.a*(1.0-face.a))/max(alpha,0.00001);
   return vec4(rgb,alpha);
 }
 ]]
 local sample=[[
   vec4 base;
   vec4 face;
   number enabled;
   if (shape.x < split) {
     base=Texel(a_base,a_rect.xy+uv*a_rect.zw);
     face=Texel(a_face,af_rect.xy+uv*af_rect.zw);
     enabled=a_layer;
   } else {
     base=Texel(b_base,b_rect.xy+uv*b_rect.zw);
     face=Texel(b_face,bf_rect.xy+uv*bf_rect.zw);
     enabled=b_layer;
   }
   vec4 result;
   if (layer_mode>1.5) {
     result=face*enabled;
   } else if (layer_mode>0.5) {
     result=base;
   } else {
     result=combine(base,face,enabled);
   }
 ]]
 local gold_source=common..[[
 vec4 effect(vec4 color, Image unused, vec2 uv, vec2 screen_coords) {
   vec2 shape=geometry(uv); number split=0.74-0.48*shape.y;
 ]]..sample..[[
   // Narrow diagonal accent, leaving the transparent rounded corners intact.
   if (layer_mode<1.5 && abs(shape.x-split)<pixel_width*0.65 && uv.y>0.045 && uv.y<0.955 && result.a>0.95)
     result.rgb=mix(result.rgb,vec3(0.91,0.75,0.39),0.85);
   return result;
 }
 ]]
 -- Piecewise irregular tear, expressed in normalized card coordinates.
 -- Clear RGBA, not a painted stripe: the scene behind the sprite can show through.
 local torn_source=common..[[
 number tear(number y) {
   if(y<0.08) return mix(0.74,0.66,y/0.08);
   if(y<0.17) return mix(0.66,0.70,(y-0.08)/0.09);
   if(y<0.24) return mix(0.70,0.59,(y-0.17)/0.07);
   if(y<0.32) return mix(0.59,0.63,(y-0.24)/0.08);
   if(y<0.43) return mix(0.63,0.48,(y-0.32)/0.11);
   if(y<0.49) return mix(0.48,0.53,(y-0.43)/0.06);
   if(y<0.61) return mix(0.53,0.39,(y-0.49)/0.12);
   if(y<0.70) return mix(0.39,0.45,(y-0.61)/0.09);
   if(y<0.77) return mix(0.45,0.32,(y-0.70)/0.07);
   if(y<0.85) return mix(0.32,0.36,(y-0.77)/0.08);
   if(y<0.93) return mix(0.36,0.23,(y-0.85)/0.08);
   return mix(0.23,0.26,(y-0.93)/0.07);
 }
 vec4 effect(vec4 color, Image unused, vec2 uv, vec2 screen_coords) {
   vec2 shape=geometry(uv);
   vec2 extra=layer_mode>1.5 ? jfus_extra_face : jfus_extra_body;
   vec4 tune=layer_mode>1.5 ? jfus_mix_face : jfus_mix_body;
   number straight=0.74-0.48*shape.y;
   number split=straight+(tear(clamp(shape.y,0.0,1.0))-straight)*tune.w;
   // Roughly 6 to 8 native pixels wide, independent of atlas resolution.
   number gap=0.042+0.014*abs(2.0*fract(shape.y*9.0)-1.0);
    // Soul layer: retain almost all facial detail, 1–2 native pixels.
   gap=gap*extra.y;
   if(abs(shape.x-split)<gap) return vec4(0.0,0.0,0.0,0.0);
 ]]..sample..[[
   return result;
 }
 ]]
 -- Organic interleaving of the original sprite pixels, not a painted overlay.
 -- Same diagonal flow on both layers; stronger streaks on the card stock.
 -- No UV distortion, so the source silhouettes and native pixel art survive.
 -- A narrow liquid seam. Rounded necks connect the two banks, while
 -- displaced UVs pull the original ink down towards the tips of each drip.
 local fluid_source=common..[[
 extern vec4 jfus_fluid;
 extern vec3 jfus_flow;
 extern number jfus_pull;
 vec4 effect(vec4 color, Image unused, vec2 uv, vec2 screen_coords) {
   vec2 shape=geometry(uv);
   vec4 tune=layer_mode>1.5 ? jfus_mix_face : jfus_mix_body;
   vec2 extra=layer_mode>1.5 ? jfus_extra_face : jfus_extra_body;
   number y=shape.y;
   number bend=0.024*sin(19.0*y)+0.012*sin(37.0*y+1.3);
   number mid=0.74-0.48*y+bend*tune.w;
   number x=shape.x-mid;
   number drag=jfus_pull*jfus_flow.z;
   number thickness=0.064*jfus_fluid.x;
   number reach=abs(x)/max(0.015,0.105*tune.z);
   number localWeight=1.0-smoothstep(0.0,1.0,reach);
   number drip=pow(0.5+0.5*cos(54.0*x+4.0*y),3.0);
   number sag=(0.012+0.080*drip)*jfus_fluid.z*(1.0+drag);
   number t=(y-0.08*sag*localWeight)*jfus_flow.x+0.085*sin(13.0*y);
   number arch=abs(2.0*fract(t)-1.0);
   number web=1.0-smoothstep(0.0,1.0,arch);
   number neck=thickness*(0.75+drag*0.36)*min(extra.y,3.0);
   number gap=neck*(1.0-jfus_fluid.y*(0.19+1.08*web));
   number dist=abs(x)-gap;
   if(dist<0.0) return vec4(0.0);
   number wet=localWeight*min(1.0,tune.x);
   vec2 p=clamp(uv+wet*vec2(x*(0.5+drag*0.12),-sag*0.78),vec2(0.008),vec2(0.992));
   vec4 aa=Texel(a_base,a_rect.xy+p*a_rect.zw);
   vec4 bb=Texel(b_base,b_rect.xy+p*b_rect.zw);
   vec4 fa=Texel(a_face,af_rect.xy+p*af_rect.zw);
   vec4 fb=Texel(b_face,bf_rect.xy+p*bf_rect.zw);
   if(layer_mode>1.5){aa=fa*a_layer;bb=fb*b_layer;}
   else if(layer_mode<0.5){aa=combine(aa,fa,a_layer);bb=combine(bb,fb,b_layer);}
   number soft=max(0.002,0.022*tune.y*jfus_flow.y);
   number ratio=smoothstep(-soft,soft,x+0.011*sin(6.28*t)*wet*extra.x);
   number alpha=mix(aa.a,bb.a,ratio);
   vec3 rgb=mix(aa.rgb*aa.a,bb.rgb*bb.a,ratio)/max(0.00001,alpha);
   number gloss=(1.0-smoothstep(0.0,0.014,abs(dist-0.009)))*(0.68+0.32*sin(41.0*y));
   return vec4(mix(rgb,vec3(1.0),min(0.85,gloss*jfus_fluid.w*0.7)),alpha);
 }
 ]]
 local mixed_source=common..[[
 number pigment(vec2 uv) {
   uv=geometry(uv);
   vec4 tune=layer_mode>1.5 ? jfus_mix_face : jfus_mix_body;
   vec2 extra=layer_mode>1.5 ? jfus_extra_face : jfus_extra_body;
   number flow=uv.x-(0.74-0.48*uv.y);
   number y=uv.y;
   number phase=y*18.0+uv.x*5.0;
   number broad=0.095*tune.z*sin(phase+1.15*tune.w*sin(y*9.0));
   number ribbons=0.068*sin(y*47.0+uv.x*13.0+1.3*tune.w*sin(y*16.0));
   number scratches=0.027*sin(y*112.0+uv.x*37.0+0.9*tune.w*sin(y*31.0));
   number strength=tune.x;
   number feather=max(0.00001,(layer_mode>1.5 ? 0.014 : 0.036)*tune.y);
   // Long curved fingers from each original cross into the other side.
   return smoothstep(-feather,feather,flow-strength*(broad+extra.x*(ribbons+scratches)));
 }
 vec4 pigment_layer(vec4 base, vec4 face, number enabled) {
   if(layer_mode>1.5) return vec4(face.rgb,face.a*enabled);
   if(layer_mode>0.5) return base;
   return combine(base,face,enabled);
 }
 vec4 effect(vec4 color, Image unused, vec2 uv, vec2 screen_coords) {
   vec4 aa=pigment_layer(Texel(a_base,a_rect.xy+uv*a_rect.zw),Texel(a_face,af_rect.xy+uv*af_rect.zw),a_layer);
   vec4 bb=pigment_layer(Texel(b_base,b_rect.xy+uv*b_rect.zw),Texel(b_face,bf_rect.xy+uv*bf_rect.zw),b_layer);
   number t=pigment(uv);
   // Interpolate premultiplied colors, then return straight alpha as in the
   // source atlas. Transparent face pixels must not contaminate visible art.
   number alpha=mix(aa.a,bb.a,t);
   vec3 rgb=mix(aa.rgb*aa.a,bb.rgb*bb.a,t)/max(alpha,0.00001);
   return vec4(rgb,alpha);
 }
 ]]
 -- Uniforms update without compiling GLSL again for every slider movement.
 local function setting(k,d)return tonumber(settings[k]) or d end
 local function layer_settings(layer)
  local face=layer=='face'
  return {geo={(setting('angle_'..layer,25.64)-25.64)*math.pi/180,(setting('position_'..layer,50)-50)/100},
   mix={setting('mix_'..layer,face and 32 or 100)/100,setting(face and 'mix_feather_face' or 'mix_feather',setting('mix_feather',100))/100,setting('width_'..layer,100)/100,setting('wave_'..layer,100)/100},
   extra={setting('brush_'..layer,100)/100,setting('tear_'..layer,face and 22 or 100)/100}}
 end
 function M.configure(next_settings)
  settings=next_settings or {};cache=setmetatable({},{__mode='v'});recent={};order={};failed={}
 end
 local function tile(c,soul)
  local p=soul and c.soul_pos or c.pos
  local a=atlas(c,soul)
  if not(a and a.image and valid(p) and a.px and a.py)then return end
  local iw,ih=a.image:getDimensions()
  if p.x<0 or p.y<0 or (p.x+1)*a.px>iw or (p.y+1)*a.py>ih then return end
  return {image=a.image,rect={p.x*a.px/iw,p.y*a.py/ih,a.px/iw,a.py/ih},sig=table.concat({tostring(a.image),p.x,p.y,a.px,a.py,iw,ih},':')}
 end
 local function remember(key,value)
  if recent[key] then for i,k in ipairs(order)do if k==key then table.remove(order,i);break end end end
  recent[key]=value;order[#order+1]=key
  if #order>48 then recent[table.remove(order,1)]=nil end
 end
 local function compose(a,b,mode,part,pull)
  part=part or 0
  local lg=love and love.graphics
  if failed[mode] or not(lg and lg.newCanvas and lg.newShader and lg.newMesh)then return end
  local aa,bb=tile(a,false),tile(b,false)
  if not(aa and bb)then return end
  local af=valid(a.soul_pos) and tile(a,true) or nil
  local bf=valid(b.soul_pos) and tile(b,true) or nil
  if (valid(a.soul_pos) and not af) or (valid(b.soul_pos) and not bf)then return end
  local native=G.ASSET_ATLAS and G.ASSET_ATLAS.Joker
  local w,h=native and native.px,native and native.py
  if not(w and h and w>0 and h>0 and w<=284 and h<=380)then return end
  local key=table.concat({aa.sig,af and af.sig or '-',bb.sig,bf and bf.sig or '-',w,h,mode,part,pull or 0},'|')
  local hit=cache[key];if hit then remember(key,hit);return hit end
  local canvas
  local pushed=false
  local ok,err=pcall(function()
   if not shaders[mode] then shaders[mode]=lg.newShader(mode=='fluid' and fluid_source or mode=='mixed' and mixed_source or mode=='torn' and torn_source or gold_source) end
   local shader=shaders[mode]
   if not mesh then mesh=lg.newMesh({{0,0,0,0,1,1,1,1},{1,0,1,0,1,1,1,1},{1,1,1,1,1,1,1,1},{0,1,0,1,1,1,1,1}},'fan','static') end
   canvas=lg.newCanvas(w,h,{format='rgba8',dpiscale=1,msaa=0});canvas:setFilter('nearest','nearest')
   lg.push('all');pushed=true
   lg.setCanvas(canvas);lg.origin();lg.setScissor();lg.setColor(1,1,1,1);lg.setColorMask(true,true,true,true)
   lg.setStencilTest();lg.setDepthMode();lg.setMeshCullMode('none');lg.setWireframe(false)
   lg.clear(0,0,0,0)
   -- Shader returns straight alpha (as original Image atlases do).
   lg.setBlendMode('replace','premultiplied');lg.setShader(shader)
   local function send(n,t)shader:send(n..'_base',t.image);shader:send(n..'_rect',t.rect)end
   send('a',aa);send('b',bb)
   shader:send('a_face',(af or aa).image);shader:send('af_rect',(af or aa).rect);shader:send('a_layer',af and 1 or 0)
   shader:send('b_face',(bf or bb).image);shader:send('bf_rect',(bf or bb).rect);shader:send('b_layer',bf and 1 or 0)
   shader:send('layer_mode',part)
   local function send_setting(name,value) if not shader.hasUniform or shader:hasUniform(name) then shader:send(name,value)end end
   for _,layer in ipairs({'background','face'})do local vals=layer_settings(layer);local suffix=layer=='face' and 'face' or 'body';for k,v in pairs(vals)do send_setting('jfus_'..k..'_'..suffix,v)end end
   if mode=='fluid' then
    shader:send('jfus_fluid',{setting('fluid_gap',100)/100,setting('fluid_bond',100)/100,setting('fluid_sag',100)/100,setting('fluid_gloss',80)/100})
    shader:send('jfus_flow',{setting('fluid_count',6),setting('fluid_blend',100)/100,setting('fluid_drag',100)/100})
    shader:send('jfus_pull',pull or 0)
   end
   if mode=='gold' then shader:send('pixel_width',1/w) end
   lg.draw(mesh,0,0,0,w,h)
  end)
  if pushed then
   local restored,why=pcall(lg.pop);if not restored then ok=false;err=why end
  end
  if not ok then failed[mode]=true;log('Arte diagonal ('..mode..') desactivado: '..tostring(err));return end
  -- name is the native fallback; Sprite.reset is handled by art.lua.
  local result={image=canvas,px=w,py=h,name='Joker',jfus_split=true,jfus_split_mode=mode,jfus_split_part=part}
  cache[key]=result;remember(key,result);return result
 end
 -- Return a base and optional soul atlas. The native floating sprite
 -- supplies animation, shadow and offset; no per-frame composition is needed.
 function M.get(a,b,torn,floating,mixed,fluid,pull)
  local function attempt(mode)
   if floating and (valid(a.soul_pos) or valid(b.soul_pos)) then
    local base=compose(a,b,mode,1,pull)
    local face=base and compose(a,b,mode,2,pull)
    if base and face then return base,face end
   end
   return compose(a,b,mode,0,pull)
  end
  if fluid then
   local base,face=attempt('fluid');if base then return base,face end
  end
  if mixed then
   local base,face=attempt('mixed');if base then return base,face end
  end
  if torn~=false then
   local base,face=attempt('torn');if base then return base,face end
  end
  return attempt('gold')
 end
 function M.stats()return #order end
 return M
end
