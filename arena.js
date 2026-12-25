// Batch all solid parts by geometry. Materials use linear instance colors.
function createArena(T){
 const renderer=new T.WebGLRenderer({alpha:true,antialias:true});
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(32,16/9,5,4500);
 const hemi=new T.HemisphereLight(0xffeeee,0x9184c7,1.65);scene.add(hemi);
 const sun=new T.DirectionalLight(0xffeedb,2.05),rim=new T.DirectionalLight(0xffab68,3);
 sun.position.set(3,7,5);rim.position.set(-3,4,-5);scene.add(sun,rim);
 const shape={box:new T.BoxGeometry(),pad:new T.SphereGeometry(1,12,8),
   bone:new T.CylinderGeometry(.73,1,1,10),tip:new T.CylinderGeometry(.06,1,1,8),
   ...fighterShapes(T)};
 const batches=new Map(),pool=[],colors=new Map(),matrix=new T.Matrix4();
 let count=0;
 function mesh(parent,geo,c,x,y,z,w,h,d){
   let obj=pool[count++];
   if(!obj){obj=new T.Object3D();pool.push(obj)}
   obj.parent=parent;obj.geo=geo;obj.c=c;obj.position.set(x,y,z);
   obj.scale.set(w,h,d);obj.rotation.set(0,0,0);return obj
 }
 const models=[0,1].map(()=>buildRig(T,scene,mesh,shape));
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
   renderer.render(scene,camera);g.drawImage(renderer.domElement,0,0,W,H)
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
 let yaw=0,follow=0,zoom=0,lastFrame=-1;
 function draw(preview=false){
   count=0;
   const res=clamp(canvas.width,640,1600);
   if(renderer.domElement.width!==res)renderer.setSize(res,res*9/16);
   floor.visible=!preview;shadows.forEach(o=>o.visible=!preview);
   contacts.forEach(o=>o.visible=!preview);
   rim.color.set(cfg[8]?0x7ddfff:0xffa568);
   if(preview){
     const menu=state==='menu';
     camera.position.set(640,menu?206:158,menu?479:1085);
     camera.lookAt(640,menu?205:158,0);
     const pair=(menu?[0,1]:sel).map((id,i)=>({id,i,face:i?-1:1,x:menu?i?817:651:i?896:384,z:0,y:0,age:0,hp:160}));
     pair.forEach((p,i)=>models[i](p,pair[1-i],true));
     flush();return
   }
   const [a,b]=F,x=(a.x+b.x)/2,z=(a.z+b.z)/2,dist=distance(a,b);
   const end=delay&&!banner.startsWith('ROUND'),impact=fx.length>15;
   const special=F.some(p=>p.at==='burst'&&p.age<22);
   const ko=end&&F.some(p=>!p.hp);
   const approach=frame<2||frame<lastFrame?1:lastFrame===frame&&!end?0:.22;
   yaw+=(facing(a,b)-yaw)*approach;follow+=(z-follow)*approach;
   if(frame<lastFrame)zoom=0;
   if(state==='fight')zoom+=((ko?136:special?90:impact?43:0)-zoom)*(end?.1:.17);lastFrame=frame;
   const range=Math.max(mode===2?960:845,dist*1.08+156)-zoom;
   const yawView=yaw+(ko?sin((110-delay)*PI/110)*.33:0);
   camera.position.set(x-sin(yawView)*range,164+range*(ko?.16:.239),follow+cos(yawView)*range);
   camera.lookAt(x,164,follow);
   const rail=cfg[8]?'!#45eaff':'!#ff8342';
   for(const side of [-1,1]){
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
     shadows[i].position.set(p.x,1,p.z);shadows[i].material.opacity=1-p.y*.005;
     models[i](p,F[1-i]);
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
   for(const p of F){
     const hit=p.impact;if(!hit)continue;
     const point=new T.Vector3(hit.x,hit.y,hit.z).project(camera);
     const cx=(point.x+1)*W/2,cy=(1-point.y)*H/2;
     const radius=(hit.heavy?58:35)+hit.age*4;
     const color=hit.guard?'#53eaff':roster[p.id].color;
     g.save();g.globalAlpha=(1-hit.age/12)*.87;g.globalCompositeOperation='lighter';
     const glow=g.createRadialGradient(cx,cy,0,cx,cy,radius);
     glow.addColorStop(0,'#fff4ca');glow.addColorStop(.22,color+'b0');glow.addColorStop(1,color+'00');
     box(cx-radius,cy-radius,radius*2,radius*2,glow);
     if(hit.heavy||hit.guard){
       g.beginPath();g.ellipse(cx,cy,radius*.51,radius*.84,p.face*.34,0,2*PI);
       g.strokeStyle=color;g.lineWidth=3;g.stroke()
     }
     g.restore()
   }
 }
 return {draw}
}
