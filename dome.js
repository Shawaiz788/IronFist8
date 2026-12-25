// Circuit Dome. Bake the grandstand, LED ribbons and steelwork once.
// The camera moves inside the stands. Only the lights need updating.
function createDome(T,scene){
 const root=new T.Group();
 scene.add(root);
 let seed=78113;
 const rnd=()=>((seed=seed*16807%2147483647)/2147483647);
 function paint(w,h,draw){
   const map=document.createElement('canvas');map.width=w;map.height=h;
   draw(map.getContext('2d'),w,h);
   const tex=new T.CanvasTexture(map);tex.colorSpace=T.SRGBColorSpace;
   return tex
 }
 function glow(c,x,y,size,color){
   const l=c.createRadialGradient(x,y,0,x,y,size);
   l.addColorStop(0,color);l.addColorStop(1,color.slice(0,7)+'00');
   c.fillStyle=l;c.fillRect(x-size,y-size,size*2,size*2)
 }
 function stripe(c,x,y,w,h,color){
   c.fillStyle=color;c.fillRect(x,y,w,h)
 }
 function mark(c,x,y,z){
   c.save();c.translate(x,y);c.scale(z,z);
   for(const f of [-1,1]){
     c.save();c.scale(f,1);c.fillStyle=f<0?'#ff6647':'#78f8ff';
     for(let j=0;j<3;j++){
       c.beginPath();c.moveTo(5,-12+j*22);c.lineTo(67,-53+j*22);
       c.lineTo(55,-27+j*22);c.lineTo(5,6+j*22);c.fill()
     }
     c.restore()
   }
   c.restore()
 }
 const panorama=paint(2048,960,(c,w,h)=>{
   const sky=c.createLinearGradient(0,0,0,h);
   sky.addColorStop(0,'#040919');sky.addColorStop(.44,'#152743');sky.addColorStop(.94,'#060a15');
   stripe(c,0,0,w,h,sky);
   // Acoustic roof baffles and floodlight trusses.
   for(let x=0;x<w;x+=64){
     stripe(c,x,12,59,224,'#0a1121');
     stripe(c,x,12,3,224,'#283952');
     for(let j=0;j<6;j++)stripe(c,x+6,32+j*30,49,3,'#233854')
   }
   function crowd(top,rows){
     for(let j=0;j<rows;j++){
       const base=top+j*18;
       stripe(c,0,base+20,w,7,'#040814');
       for(let i=0;i<134;i++){
         const x=i*15.4+rnd()*6,y=base+rnd()*9;
         if((i+4)%33<2){stripe(c,x,y+2,10,2,'#5c728f');continue}
         const a=rnd(),shirt=a<.18?'#23395a':a<.34?'#273045':a<.39?'#632944':'#0d162b';
         c.fillStyle=shirt;
         c.beginPath();c.ellipse(x,y+13,8,11,0,0,Math.PI*2);c.fill();
         if(rnd()<.25){
           c.strokeStyle=shirt;c.lineWidth=3;c.beginPath();c.moveTo(x-9,y-7);
           c.lineTo(x,y+14);c.lineTo(x+10,y-6);c.stroke()
         }
         c.fillStyle='#495575';c.beginPath();c.arc(x,y,4.5,0,Math.PI*2);c.fill();
         c.fillStyle='#11182c';c.beginPath();c.arc(x,y+1,4.4,0,Math.PI*2);c.fill();
         if(rnd()<.15){
           const tint=rnd()<.27?'#fa4166':'#87cbff';
           glow(c,x,y,8,tint+'99');stripe(c,x-1,y-1,3,2,tint)
         }
       }
     }
   }
   crowd(249,10);crowd(494,13);
   for(let j=0;j<2;j++){
     const y=j?449:202;
     stripe(c,0,y-14,w,59,'#080e1f');
     stripe(c,0,y-14,w,3,'#647794');
     stripe(c,0,y+39,w,2,'#496485');
     for(let x=0;x<w;x+=256){
       const accent=(x/256+j)%2?'#18cbed':'#f73550';
       stripe(c,x,y,254,29,accent+'38');
       stripe(c,x,y,252,2,accent);stripe(c,x,y+28,252,1,accent);
       c.font='italic 900 19px Arial';c.fillStyle=accent;
       c.fillText('C I R C U I T   /   0 8',x+47,y+21);
       for(let n=0;n<3;n++)stripe(c,x+9+n*7,y+7,4,16,accent);
       for(let n=0;n<29;n+=3)stripe(c,x,y+n,256,1,'#070a1e66')
     }
   }
   for(let x=0;x<w;x+=256){
     for(let j=0;j<3;j++)for(let k=0;k<7;k++){
       const u=x+69+k*19,y=152+j*13;
       glow(c,u,y,34,'#6dc4ff6b');stripe(c,u-6,y-4,13,8,'#d3eeff')
     }
     glow(c,x+128,173,175,'#85d9ff48');
     stripe(c,x-7,42,14,401,'#050d1b');stripe(c,x-5,49,2,369,'#7992ae')
   }
   // Suspended steel scoreboard with an original split-wing emblem.
   for(const x of [1024,256,1792]){
     const s=x===1024?1:.62;
     c.save();c.translate(x,337);c.scale(s,s);
     for(const f of [-1,1]){
       stripe(c,f*98-2,-360,5,350,'#080c1b');
       glow(c,f*124,0,178,f<0?'#ff274955':'#1fe2ff55')
     }
     c.save();c.rotate(Math.PI/4);
     for(const [r,color] of [[127,'#0d1930'],[119,'#507999'],[115,'#050d1a'],[106,'#24556e'],[102,'#08162b']])
       stripe(c,-r,-r,2*r,2*r,color);
     c.restore();mark(c,0,-4,1.37);c.restore()
   }
   for(let i=0;i<11000;i++)stripe(c,rnd()*w,rnd()*h,1,1,'#afdcff34')
 });
 panorama.wrapS=T.RepeatWrapping;panorama.repeat.x=-4;panorama.offset.x=.5;
 const stand=new T.Mesh(new T.CylinderGeometry(1550,1550,1152,96,1,true),
   new T.MeshBasicMaterial({map:panorama,side:T.BackSide}));
 stand.position.set(640,144,0);root.add(stand);
 const deck=paint(2048,1024,(c,w,h)=>{
   c.translate(1024,512);
   const grad=c.createRadialGradient(0,0,20,0,0,780);
   grad.addColorStop(0,'#41516a');grad.addColorStop(.62,'#252f47');grad.addColorStop(1,'#0d152a');
   stripe(c,-1024,-512,w,h,grad);
   for(let x=-1024;x<1024;x+=128)for(let y=-512;y<512;y+=128){
     c.strokeStyle='#050a1c88';c.lineWidth=2;c.strokeRect(x,y,128,128);
     stripe(c,x+1,y+1,126,1,'#98acc03d');
     for(const s of [5,122])for(const t of [5,122])stripe(c,x+s,y+t,2,2,'#6e7995')
   }
   function arc(r,width,color,a=0,b=2*Math.PI){
     c.strokeStyle=color;c.lineWidth=width;c.beginPath();c.arc(0,0,r,a,b);c.stroke()
   }
   arc(235,48,'#0e192e');arc(264,2,'#7f9fbc');arc(210,3,'#90a8c8');
   for(let j=0;j<120;j++){
     const a=j*Math.PI/60,col=j<30||j>=90?'#2de4ff':'#ff503d';
     arc(241,j%5?3:11,'#8396b5',a,a+.012);
     arc(221,6,col,a,a+.049);
     if(j%10===0)arc(254,3,col,a,a+.45)
   }
   mark(c,0,-4,1.55);
   for(const f of [-1,1]){
     const color=f>0?'#17cdff':'#ff4949';
     glow(c,f*386,-168,265,color+'44');
     stripe(c,-620,f*270,1240,3,color);
     for(let k=-9;k<=9;k++)stripe(c,k*64,f*275,34,3,'#deeaff');
     c.save();c.translate(f*401,0);c.rotate(-f*Math.PI/2);
     c.fillStyle='#8596b3';c.font='italic 900 31px Arial';c.textAlign='center';c.fillText('C I R C U I T   0 8',0,0);
     c.restore()
   }
   // A dark service strip outside the cage separates the deck from the stands.
   stripe(c,-1024,-512,w,206,'#080e1bf7');
   stripe(c,-1024,-306,384,818,'#0b1220f0');
   stripe(c,640,-306,384,818,'#0b1220f0');
   for(const f of [-1,1]){
     stripe(c,620*f,-301,4,602,'#73e4ff');
     stripe(c,624*f,-301,14*f,602,'#0f1c36')
   }
   for(let i=0;i<42000;i++)stripe(c,rnd()*1700-850,rnd()*820-410,rnd()*6+.5,.7,i%2?'#00051b37':'#d9edff21')
 });
 deck.anisotropy=4;
 const floor=new T.Mesh(new T.PlaneGeometry(2048,1024),new T.MeshStandardMaterial({map:deck,roughness:.86,metalness:.07}));
 floor.position.set(640,0,0);floor.rotation.x=-Math.PI/2;root.add(floor);
 // Print the fence as a repeating alpha-tested panel so the crowd remains visible.
 const cage=paint(512,384,(c,w,h)=>{
   for(const s of [-1,1])for(let j=-384;j<1024;j+=32){
     c.strokeStyle='#0b1324db';c.lineWidth=4;
     c.beginPath();c.moveTo(j,0);c.lineTo(j+s*h,h);c.stroke();
     c.strokeStyle='#819bb558';c.lineWidth=1;
     c.beginPath();c.moveTo(j+2,0);c.lineTo(j+s*h+2,h);c.stroke()
   }
   stripe(c,0,0,w,16,'#0d1524');stripe(c,0,1,w,6,'#4eb2e3');
   stripe(c,0,320,w,64,'#070e1b');stripe(c,0,329,w,2,'#2968a0');
   stripe(c,0,370,w,7,'#72efff');
   for(let i=0;i<2;i++){
     stripe(c,i*256+53,344,146,11,'#80303d');
     stripe(c,i*256+64,345,123,8,'#ff4a47')
   }
   stripe(c,0,0,34,h,'#141d33');stripe(c,5,11,20,h-26,'#205777');
   stripe(c,8,18,4,h-47,'#a3ffff');stripe(c,22,18,2,h-47,'#a3ffff')
 });
 cage.wrapS=T.RepeatWrapping;cage.repeat.x=8;cage.anisotropy=4;
 const fenceGroup=new T.Group();root.add(fenceGroup);
 function fence(x,z,width,angle){
   const texture=cage.clone();texture.repeat.x=Math.round(width/160);texture.needsUpdate=true;
   const panel=new T.Mesh(new T.PlaneGeometry(width,122),
     new T.MeshBasicMaterial({map:texture,transparent:true,side:T.DoubleSide,depthWrite:false}));
   panel.position.set(x,61,z);panel.rotation.y=angle;fenceGroup.add(panel);
   return panel
 }
 fence(640,-307,1280,0);
 const ends=[fence(0,0,614,Math.PI/2),fence(1280,0,614,-Math.PI/2)];
 const haze=paint(128,512,(c,w,h)=>{
   for(let j=0;j<h;j++){
     const b=3+j*.116,grad=c.createLinearGradient(64-b,0,64+b,0);
     grad.addColorStop(0,'#ffffff00');grad.addColorStop(.19,'#ffffff46');grad.addColorStop(.5,'#ffffffcc');
     grad.addColorStop(.81,'#ffffff46');grad.addColorStop(1,'#ffffff00');
     c.globalAlpha=(1-j/h)**.68;stripe(c,0,j,w,1,grad)
   }
 });
 const shafts=[];
 for(const f of [-1,1])for(let j=0;j<5;j++){
   const beam=new T.Mesh(new T.PlaneGeometry(j%2?56:172,805).translate(0,-402.5,0),
     new T.MeshBasicMaterial({map:haze,color:j%2?0xff3465:0x58bcff,transparent:true,
       blending:T.AdditiveBlending,opacity:j%2?.54:.42,depthWrite:false,side:T.DoubleSide}));
   beam.position.set(640+f*(135+j*239),565,-780-j*87);root.add(beam);
   shafts.push({beam,j,f})
 }
 function update(enabled,yaw,mid,preview){
   root.visible=enabled;
   if(!enabled)return;
   floor.visible=fenceGroup.visible=!preview;
   // Hide the side nearest the camera during an orbit.
   ends[0].visible=sin(yaw)<.12||mid>545;
   ends[1].visible=sin(yaw)>-.12||mid<735;
   for(const {beam,j,f} of shafts){
     beam.visible=!cfg[11]||j%2===0;
     beam.rotation.z=f*((j%2?-.55:.32)+.28*sin(clock*.009+j*2.5))
   }
 }
 return {root,update}
}
