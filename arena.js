// Batch all solid parts by geometry. Materials use linear instance colors.
function createArena(T){
 const renderer=new T.WebGLRenderer({alpha:true,antialias:true});
 const gl=renderer.getContext();
 renderLimit=Math.min(gl.getParameter(gl.MAX_RENDERBUFFER_SIZE),gl.getParameter(gl.MAX_VIEWPORT_DIMS)[0]);
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(32,16/9,5,4500);
 const hemi=new T.HemisphereLight(0xffeeee,0x9184c7,1.37);scene.add(hemi);
 const sun=new T.DirectionalLight(0xffeedb,2.3),rim=new T.DirectionalLight(0xffab68,4.4);
 sun.position.set(3,6,5);rim.position.set(-1,3,-6);scene.add(sun,rim);
 const shape={box:new T.BoxGeometry(),pad:new T.SphereGeometry(1,12,8),
   bone:new T.CylinderGeometry(.73,1,1,10),tip:new T.CylinderGeometry(.06,1,1,8),
   human:true,...fighterShapes(T)};
 const batches=new Map(),pool=[],colors=new Map(),matrix=new T.Matrix4();
 let count=0;
 function mesh(parent,geo,c,x,y,z,w,h,d){
   let obj=pool[count++];
   if(!obj){obj=new T.Object3D();pool.push(obj)}
   obj.parent=parent;obj.geo=geo;obj.c=c;obj.position.set(x,y,z);
   obj.scale.set(w,h,d);obj.rotation.set(0,0,0);return obj
 }
 const models=[0,1].map((_,i)=>{
   if(!fighters3D.length)return buildRig(T,scene,mesh,shape);
   let active;
   return (p,o,preview=false)=>{
     const actor=actorFor(p);
     if(actor!==active){
       if(active)scene.remove(active.root);
       scene.add(actor.root);active=actor
     }
     actor.display(p,o,preview);
     if(!preview)['Left','Right'].forEach((side,j)=>{
       const patch=contacts[i*2+j],toe=actor.point(side+'ToeBase');
       patch.position.set(toe.x,1.5,toe.z);patch.material.opacity=clamp(1-toe.y/52,0,1)
     })
   }
 });
 function flush(){
   scene.updateMatrixWorld();
   for(const b of batches.values())b.count=0;
   for(let i=0;i<count;i++){
     const obj=pool[i],lit=obj.c.startsWith('!'),key=obj.geo.id*2+Number(lit);
     let batch=batches.get(key);
     if(!batch){
       batch=new T.InstancedMesh(obj.geo,lit?new T.MeshBasicMaterial():new T.MeshStandardMaterial({roughness:.74}),obj.geo===shape.pad||obj.geo===shape.tip?384:128);
       batch.count=0;batch.frustumCulled=false;scene.add(batch);batches.set(key,batch)
     }
     obj.updateMatrix();matrix.multiplyMatrices(obj.parent.matrixWorld,obj.matrix);
     if(!colors.has(obj.c))colors.set(obj.c,new T.Color(obj.c.replace('!','')));
     batch.setColorAt(batch.count,colors.get(obj.c));batch.setMatrixAt(batch.count++,matrix)
   }
   for(const b of batches.values()){
     b.instanceMatrix.needsUpdate=true;b.instanceColor.needsUpdate=true
   }
   renderer.render(scene,camera);g.drawImage(renderer.domElement,view.x,view.y,view.w,view.h)
 }
 function deckTexture(){
   const map=document.createElement('canvas');map.width=2048;map.height=1024;
   const ctx=map.getContext('2d');ctx.translate(1024,512);
   const grad=ctx.createRadialGradient(0,0,50,0,0,870);
   grad.addColorStop(0,'#43465b');grad.addColorStop(1,'#141827');
   ctx.fillStyle=grad;ctx.fillRect(-1024,-512,2048,1024);
   for(let x=-1024;x<1024;x+=128)for(let y=-512;y<512;y+=128){
     ctx.strokeStyle='#161927';ctx.lineWidth=2;ctx.strokeRect(x,y,128,128);
     ctx.fillStyle='#93939c';ctx.fillRect(x+6,y+6,3,3);ctx.fillRect(x+119,y+119,3,3)
   }
   ctx.strokeStyle='#c6bbb0';ctx.lineWidth=5;ctx.strokeRect(-610,-210,1220,420);
   for(const radius of [163,174]){
     ctx.beginPath();ctx.arc(0,0,radius,0,2*PI);ctx.stroke()
   }
   ctx.fillStyle='#a29c9d';ctx.font='italic 900 160px Arial';ctx.textAlign='center';ctx.fillText('08',0,56);
   ctx.fillStyle='#ffa761';
   for(let x=-596;x<610;x+=30)for(let f of [-1,1])ctx.fillRect(x,f*231,16,6);
   for(let i=0;i<32000;i++){
     ctx.fillStyle=i%2?'#09081a17':'#fbe6dd0c';ctx.fillRect(Math.random()*2048-1024,Math.random()*1024-512,Math.random()*19,2)
   }
   const tex=new T.CanvasTexture(map);tex.colorSpace=T.SRGBColorSpace;tex.anisotropy=4;return tex
 }
 const floor=new T.Mesh(new T.PlaneGeometry(2048,1024),new T.MeshStandardMaterial({map:deckTexture()}));
 floor.rotation.x=-PI/2;floor.position.set(640,0,0);scene.add(floor);
 const shadows=makeShadows();
 // Reuse the soft shadow texture for small contact patches beneath each boot.
 const contacts=Array.from({length:4},()=>{
   const patch=shadows[0].clone();
   patch.material=patch.material.clone();patch.scale.set(.31,.34,1);
   scene.add(patch);return patch
 });
 function makeShadows(){
   const map=document.createElement('canvas');map.width=map.height=128;
   const ctx=map.getContext('2d'),v=ctx.createRadialGradient(64,64,0,64,64,64);
   v.addColorStop(0,'#030418ed');v.addColorStop(.55,'#070822bb');v.addColorStop(1,'#07082200');
   ctx.fillStyle=v;ctx.fillRect(0,0,128,128);
   return [0,1].map(()=>{
     const o=new T.Mesh(new T.PlaneGeometry(260,144),new T.MeshBasicMaterial({map:new T.CanvasTexture(map),transparent:true,depthWrite:false}));
     o.rotation.x=-PI/2;scene.add(o);return o
   })
 }
 let yaw=0,follow=0,zoom=0,lastFrame=-1,pan=640,lastClock=0,altitude=0,lastPair,dome;
 const flash=new T.PointLight(0xffa557,0,316,1.6);
 scene.add(flash);
 function draw(preview=false){
   count=0;
   const res=sceneWidth(),height=sceneHeight();
   if(renderer.domElement.width!==res||renderer.domElement.height!==height)renderer.setSize(res,height,false);
   if(camera.aspect!==view.w/view.h){
     camera.aspect=view.w/view.h;
     camera.fov=360/PI*Math.atan(Math.tan(16*PI/180)*view.h/H);
     camera.updateProjectionMatrix()
   }
   const stadium=cfg[8]===2;
   if(stadium&&!dome)dome=createDome(T,scene);
   if(dome)dome.update(stadium,yaw,640,preview);
   floor.visible=!preview&&!stadium;shadows.forEach(o=>o.visible=!preview);
   contacts.forEach(o=>o.visible=!preview&&!!cfg[13]);
   rim.color.set(cfg[8]?0x7ddfff:0xffa568);
   sun.color.set(stadium?0xfff1df:cfg[8]?0xcedeff:0xffeedb);
   hemi.color.set(stadium?0xd9e6ff:cfg[8]?0xb9d7ff:0xffeeee);
   rim.intensity=stadium?6.9:4.4;
   sun.intensity=stadium?3.3:2.3;
   hemi.intensity=stadium?1.65:1.37;
   const hit=preview?null:F.find(p=>p.impact&&p.impact.age<7)?.impact;
   flash.intensity=hit&&!cfg[11]?(hit.heavy?6200:2800)*(1-hit.age/7):0;
   if(hit){
     flash.position.set(hit.x,hit.y+16,hit.z+58);
     flash.color.set(hit.guard?0x6fefff:0xff9041)
   }
   if(preview){
     const menu=state==='menu';
     camera.position.set(640,menu?207:158,menu?408+5*sin(clock*.012):1090);
     camera.lookAt(640,menu?203:158,0);
     const pair=(menu?[0,1]:sel).map((id,i)=>({id,i,face:i?-1:1,x:menu?i?810:643:i?896:384,z:0,y:0,age:0,hp:160}));
     pair.forEach((p,i)=>models[i](p,pair[1-i],true));
     flush();return
   }
   const [a,b]=F,x=(a.x+b.x)/2,z=(a.z+b.z)/2,dist=distance(a,b);
   const end=delay&&!banner.startsWith('ROUND'),impact=fx.length>15;
   const special=F.some(p=>p.at==='burst'&&p.age<22);
   const ko=end&&F.some(p=>!p.hp);
   // Let each impact carry the action across the screen before panning.
   // Use elapsed ticks so the trajectory is independent of the render cap.
   const resetView=lastPair!==F||frame<lastFrame;
   const elapsed=resetView?1:Math.min(12,Math.max(0,clock-lastClock));
   const damp=k=>resetView?1:1-Math.pow(1-k,elapsed);
   const lift=Math.max(a.y,b.y);
   if(state==='fight'||resetView){
     yaw+=(facing(a,b)-yaw)*damp(.18);
     follow+=(z-follow)*damp(.17);
     pan+=(x-pan)*damp(.092);
     pan=clamp(pan,x-67,x+67);
     const targetZoom=ko?73:special?52:impact?21:0;
     zoom+=(targetZoom-zoom)*damp(.15);
     altitude+=(lift*.27-altitude)*damp(.21)
   }
   lastPair=F;lastClock=clock;lastFrame=frame;
   const wide=mode===2?920:747;
   const range=Math.max(wide+altitude*1.66,dist*1.14+169+abs(x-pan)*1.8)-zoom;
   const yawView=yaw+(ko?sin((110-delay)*PI/110)*.28:0);
   const focus=(mode===2?150:156)+altitude;
   camera.position.set(pan-sin(yawView)*range,focus+range*(ko?.097:.154),follow+cos(yawView)*range);
   camera.lookAt(pan,focus,follow);
   if(stadium)dome.update(true,yaw,x,false);
   const rail=cfg[8]?'!#45eaff':'!#ff8342';
   if(!stadium)for(const side of [-1,1]){
     const back=side*296;
     if((back-follow)*cos(yaw)<0){
       for(let j=-7;j<=7;j++){
         const xx=640+j*132;
         mesh(scene,shape.box,'#1b2033',xx,57,back,13,114,13);
         mesh(scene,shape.box,rail,xx,94,back,15,6,15)
       }
       for(const h of [24,62,107])mesh(scene,shape.box,h===62?rail:'#191f34',640,h,back,1850,h===62?3:9,8)
     }
     mesh(scene,shape.box,rail,640,2,side*211,1220,2,4);
     const wall=640+side*627;
     if((wall-x)*sin(yaw)<40&&abs(wall-x)>223){
       for(const h of [12,63,112])mesh(scene,shape.box,h===63?rail:'#1e2539',wall,h,0,9,8,590);
       for(const zz of [-285,-145,0,145,285])mesh(scene,shape.box,'#181e30',wall,60,zz,20,120,20)
     }
   }
   F.forEach((p,i)=>{
     models[i](p,F[1-i]);
     const hip=actorFor(p)?.point('Hips');
     shadows[i].position.set(hip?.x??p.x,1,hip?.z??p.z);shadows[i].material.opacity=1-p.y*.005;
     if(p.meter>=100||p.parry||p.splat){
       for(let j=0;j<13;j++){
         const a=clock*.07+j*.49;
         mesh(scene,shape.tip,'!'+(p.parry?'#33eaff':roster[p.id].light),p.x+cos(a)*80,8+(clock+j*8)%40,p.z+sin(a)*45,2,13,2)
       }
     }
   });
   for(const v of fx){
     const len=5+Math.hypot(v.vx,v.vy)*.94;
     const spark=mesh(scene,shape.tip,'!'+v.c,v.x+v.vx*1.25,550-v.y-v.vy*1.25,v.z,2,len,2);
     spark.rotation.z=Math.atan2(-v.vx,-v.vy)
   }
   let boot=0;
   for(let i=0;i<count;i++){
     const obj=pool[i];
     if(obj.geo!==shape.sole)continue;
     const patch=contacts[boot++];
     patch.position.copy(obj.position);
     obj.parent.localToWorld(patch.position);
     patch.material.opacity=clamp(1-(patch.position.y-14)/40,0,1);
     patch.position.y=1.5
   }
   flush();
   if(debugHits){
     g.save();
     for(const p of F){
       const body=bodyVolume(p),top=project(p.x,body.high,p.z),bottom=project(p.x,body.low,p.z);
       const scale=(bottom[1]-top[1])/(body.high-body.low);
       g.strokeStyle='#56fadc50';g.lineWidth=scale*body.radius*2;g.lineCap='round';
       g.beginPath();g.moveTo(...top);g.lineTo(...bottom);g.stroke();
       const hit=attackVolume(p,F[1-p.i]);
       if(hit){
         const {point,radius}=hit,at=project(point.x,point.y,point.z);
         g.beginPath();g.arc(...at,radius*scale,0,PI*2);g.lineWidth=2;
         g.strokeStyle=activeFrame(p)?'#ff6840':'#ffe7ad';g.stroke();
         if(activeFrame(p)){g.fillStyle='#ff503ea6';g.fill()}
       }
       const status=p.at?activeFrame(p)?'ACTIVE':p.age<moves[p.at][3]?'STARTUP':'RECOVERY':p.block?'BLOCK':p.stun?'HIT':p.motion?.state||'IDLE';
       const text=status+(p.at?'  '+p.age:''),width=text.length*10+16;
       const x=top[0],y=top[1]-scale*body.radius-9;
       box(x-width/2,y-17,width,22,'#091023eb');
       label(text,x,y,14,activeFrame(p)?'#ffae79':white,'center',false)
     }
     g.restore()
   }
   for(const p of F){
     const hit=p.impact;
     if(hit)drawImpact(p,hit);
     const age=frame-p.landed;
     if(age>=0&&age<17)floorShock(p,age/17);
     if(p.splat>11)wallShock(p,(23-p.splat)/12)
   }
 }
 const project=(x,y,z)=>{
   const v=new T.Vector3(x,y,z).project(camera);
   return [640+v.x*view.w/2,360-v.y*view.h/2]
 };
 function floorShock(p,t){
   const [x,y]=project(p.x,3,p.z);
   g.save();g.translate(x,y);g.globalAlpha=(1-t)*.62;
   for(let i=0;i<12;i++){
     const speed=67+(i*73)%95;
     const u=(i%2?1:-1)*(22+t*speed);
     const v=-t*(9+i%5*11);
     oval(u,v,2+t*4,1+t*3,'#edfaff94')
   }
   g.beginPath();g.ellipse(0,0,65+134*t,10+23*t,0,0,PI*2);
   g.lineWidth=3-t*2;g.strokeStyle='#c2e4ffae';g.stroke();g.restore()
 }
 function wallShock(p,t){
   const [x,y]=project(p.x-p.face*40,96,p.z);
   g.save();g.translate(x,y);g.globalAlpha=1-t;
   for(let i=0;i<16;i++){
     const a=i*1.8;
     const x0=p.face*(25+t*(100+cos(a)*93)),y0=sin(a)*(61+t*140);
     line(x0,y0,x0+p.face*19,y0+sin(a)*16,i%3?'#f5ebd4':'#ff8734',1+i%3)
   }
   g.restore()
 }
 function drawImpact(p,hit){
   const [cx,cy]=project(hit.x,hit.y,hit.z);
   const t=hit.age/12,heavy=hit.heavy&&!hit.guard,burst=hit.key==='burst';
   const r=(burst?100:heavy?68:36)+t*54;
   const color=hit.guard?'#54d9ff':burst?'#ff2640':roster[p.id].color;
   g.save();g.translate(cx,cy);g.scale(p.face,1);
   g.globalAlpha=(1-t)*.89;g.globalCompositeOperation='lighter';
   const glow=g.createRadialGradient(0,0,0,0,0,r);
   glow.addColorStop(0,'#fffddb');glow.addColorStop(.16,color+'bc');glow.addColorStop(1,color+'00');
   box(-r,-r,r*2,r*2,glow);
   const count=heavy?16:8;
   for(let i=0;i<count;i++){
     const a=i*2.399+.47*(hit.z%3),d=r*(.55+i%4*.24);
     const x=cos(a),y=sin(a),start=(.07+t)*d,width=(1-t)*(heavy?3.3:1.8);
     poly(i%2?color+'bd':'#ffeac3aa',x*start-y*width,y*start+x*width,
       x*d,y*d,x*start+y*width,y*start-x*width)
   }
   if(heavy||hit.guard){
     g.beginPath();g.ellipse(0,0,r*.5,r*.87,hit.level==='L'?1.31:.4,-1.91,2.44);
     g.lineWidth=3.5*(1-t);g.strokeStyle=color;g.stroke()
   }
   if(burst)for(let i=0;i<5;i++){
     g.beginPath();g.moveTo(0,0);
     for(let j=1;j<12;j++){
       const a=i*1.29+.11*sin(i*21+j*23+t);
       g.lineTo(cos(a)*j*17,sin(a)*j*18)
     }
     g.lineWidth=i%2?1.3:2.6;g.strokeStyle=i%2?'#fff0e8':'#ff362f';g.stroke()
   }
   g.restore()
 }
 return {draw}
}
