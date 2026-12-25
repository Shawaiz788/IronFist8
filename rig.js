// Smooth elliptical cross sections. Each row is height, front radius,
// lateral radius, optional forward offset. All fighters share these buffers.
function fighterShapes(T){
 function loft(rows,n=16){
   const pos=[],indices=[];
   for(const [y,x,z,offset=0] of rows){
     for(let i=0;i<n;i++){
       const a=2*Math.PI*i/n,k=pos.length/3,next=k+1-(i===n-1?n:0);
       pos.push(offset+x*Math.cos(a),y,z*Math.sin(a));
       if(k>=n)indices.push(k-n,k,next,next,next-n,k-n)
     }
   }
   const geo=new T.BufferGeometry();
   geo.setAttribute('position',new T.Float32BufferAttribute(pos,3));
   geo.setIndex(indices);geo.computeVertexNormals();return geo
 }
 return {
   cuff:new T.CylinderGeometry(1,1,1,16),
   skull:loft([[-21,0,0,11],[-20,6,7,10],[-16,12,12,5],[-9,17,15,1],
     [-3,19,16.5,0],[1,18,16,-1],[5,20,17,-1],[12,18,16,-2],[19,13,12,-2],[23,0,0,-2]],24),
   nose:loft([[-8,0,0,17],[-6,4,3.5,19],[-4,4,3,19],[4,1,2,17]]),
   hair:loft([[-12,0,0,-13],[-5,10,15,-11],[6,18,18,-5],[11,22,19,-2],[18,20,18,-4],[24,14,13,-5],[27,0,0,-7]]),
   trunk:loft([[-.12,0,0],[0,21,28],[.19,20,26],[.32,19,25],[.55,22,30],
     [.78,26,37,2],[.93,26,42,1],[1,21,40],[1.08,16,25],[1.15,10,13],[1.17,0,0]],24),
   thigh:loft([[-.2,0,0],[-.12,16,16],[0,21,19],[.24,22,20],[.55,20,18],[.78,16,15],[.91,17,15],[1,14,14],[1.14,0,0]]),
   calf:loft([[-.13,0,0],[0,14,14],[.13,15,14],[.32,17,15],[.55,14,13],[.84,10,10],[1,11,10],[1.1,0,0]]),
   upper:loft([[-.26,0,0],[-.18,13,13],[0,18,18],[.16,18,17],[.34,15,14],[.53,16,14],[.72,14,13],[.95,10,10],[1.15,0,0]]),
   fore:loft([[-.16,0,0],[0,11,11],[.18,14,13],[.34,13,12],[.66,9,9],[.9,8,7],[1,0,0]]),
   boot:loft([[-13,0,0,9],[-13,24,12,10],[-8,25,13,10],[-4,24,13,10],[0,20,12,6],[6,14,12,1],[15,12,11],[16,0,0]]),
   sole:loft([[-14,0,0,10],[-14,25,13,10],[-10,25,13,10],[-9,0,0,10]]),
   glove:loft([[-13,0,0],[-11,10,9],[-6,14,12],[5,14,13],[11,11,11],[14,0,0]])
 }
}

// Advance only on simulation ticks so hit stop and pause hold the pose.
function updateFootwork(p,x,z){
 const s=p.motion??={travel:0,gait:0,duck:0,cover:0,rush:0,side:0};
 const travel=Math.hypot(p.x-x,p.z-z),run=p.dash;
 const direction=run?Math.sign((p.x-x)*p.face):p.walk*p.face;
 const walking=direction&&travel>.01&&!p.stun&&!p.fall;
 s.state=p.fall||p.y?'DOWN':p.stun?'HIT':p.at?'ATTACK':p.parry?'PARRY':
   p.block?'BLOCK':p.step?'SIDESTEP':p.dash?'DASH':p.crouch?p.guard?'LOW BLOCK':'CROUCH':
   walking?direction>0?'WALK FORWARD':'WALK BACK':p.guard?'BLOCK':'IDLE';
 if(walking)s.travel+=direction*Math.min(10,travel);
 s.gait=clamp(s.gait+(walking?.3:-.2),0,1);
 if(!s.gait)s.travel=0;
 s.duck=clamp(s.duck+(p.crouch?.25:-.2),0,1);
 s.cover=clamp(s.cover+((p.guard||p.block) ? .34 : -.24),0,1);
 s.rush=clamp(s.rush+(run?.33:-.2),0,1);
 s.side=p.step?s.side+(p.z-z)*p.face:0
}

// +X toward the opponent, +Y up, -Z lead side.
function buildRig(T,scene,mesh,shape){
 const root=new T.Group(),vec=(...a)=>new T.Vector3(...a),up=vec(0,1,0);
 scene.add(root);
 const between=(a,b,t)=>a.clone().lerp(b,t),offset=(v,x,y,z=0)=>v.clone().add(vec(x,y,z));
 const smooth=t=>{t=clamp(t,0,1);return t*t*(3-2*t)};
 function joint(start,end,pole,length){
   const dir=end.clone().sub(start),span=Math.min(dir.length(),length*1.997);
   dir.normalize();end.copy(start).addScaledVector(dir,span);
   pole.addScaledVector(dir,-pole.dot(dir)).normalize();
   return between(start,end,.5).addScaledVector(pole,Math.sqrt(length**2-span**2/4))
 }
 function part(geo,color,v,w=1,h=1,d=1){
   return mesh(root,geo,color,v.x,v.y-40,v.z,w,h,d)
 }
 function pad(color,v,w,h=w,d=w){return part(shape.pad,color,v,w,h,d)}
 function bone(color,a,b,r,depth=r,geo=shape.bone){
   const axis=b.clone().sub(a),m=part(geo,color,between(a,b,.5),r,axis.length()+.1,depth);
   m.quaternion.setFromUnitVectors(up,axis.normalize());return m
 }
 function limb(geo,color,a,b,mass){
   const axis=b.clone().sub(a);
   part(geo,color,a,mass,axis.length(),mass).quaternion.setFromUnitVectors(up,axis.normalize())
 }
 function band(color,a,b,from,to,r){
   bone(color,between(a,b,from),between(a,b,to),r,r,shape.cuff)
 }
 // Crossfade interrupted actions in joint target space before solving the limbs.
 let owner,previousMove,lastTargets,from,blendStart,human,humanKey;
 return function pose(p,opponent,preview=false){
   let {id,at,age,face}=p,{color:c,light:l,dark:d,skin,hair,shade}=roster[id];
   if(preview||p!==owner){owner=p;from=null;lastTargets=null}
   else if(previousMove&&previousMove!==at&&(!at||age<6)){
     from=lastTargets;blendStart=frame
   }
   previousMove=at;
   if(frame-blendStart>=5)from=null;
   lastTargets={};
   function blend(key,v){
     if(from?.[key])v.lerp(from[key],1-smooth((frame-blendStart+1)/6));
     lastTargets[key]=v.clone();
   }
   if(p.i&&id===opponent.id){c='#e7f2ff';d='#4b5484';l='#fff9b2'}
   const key=cfg[11]===1||!shape.human?'':id+c;
   if(humanKey!==key){
     human?.dispose();humanKey=key;
     human=key?createHuman(T,root,id,{color:c,light:l,dark:d,skin,hair}):null
   }
   const arms=[],legs=[];
   const black='#111424',cloth=['#303448','#e0e7f2','#37364a','#115865','#eddef9'][id],
     mass=[1,.88,1.21,1.12,.91][id],t=(preview?clock:frame)*[.091,.12,.054,.055,.08][id]+id,
     s=p.motion||{},gait=s.gait||0,rush=s.rush||0,phase=((s.travel||0)%72+72)%72/72,
     shuffle=(.25-abs(phase-.5))*72*gait,
     step=p.step?sin(PI*p.step/22):0,side=s.side||0,
     m=moves[at],u=m?clamp(age/m[3],0,1):0,
     recovery=m?clamp((age-m[3]-m[4])/m[5],0,1):0,
     kick=m?.[1]>2,low=m?.[2]==='L',throwing=m?.[2]==='T',
     kneeStrike=at==='knee',hook=at==='hook'||at==='rapid',swing=tracking.has(at),
     rear=m?.[1]%2===0,turn=m?(rear?-1:1):0,
     drive=smooth((u-.17)/.83)*(1-smooth(recovery/.88)),
     strike=smooth((u-(kick?.49:.32))/(kick?.51:.68))*(1-smooth(recovery/.61)),
     chamber=kick?smooth(u/.55)*(1-smooth((recovery-.18)/.72)):0,
     wind=sin(PI*u)*(1-u)*1.52,twist=turn*(drive*(rear?1.26:.42)-wind*.36),
     // Hold contact through hit stop, then let the defender recoil.
     recoil=opponent.impact&&!opponent.impact.guard?smooth((opponent.impact.age+.7)/4):1,
     hurt=clamp((p.stun||0)/14,0,1)*recoil,air=clamp(p.y/75,0,1),
     duck=Math.max((s.duck||0)*58,low?drive*42:at==='lift'||at==='weave'?wind*43:0),
     crouch=duck+step*14+rush*14+(at==='body'||at==='hammer'?drive*18:0),
     aim=preview?.32:p.at&&!swing?p.aim:facing(p,opponent);
   // Phase-align the recorded wind-up, contact and recovery with frame data.
   const clip=kick?captures.kick:m?(rear?captures.cross:captures.jab):captures.guard;
   const sample=m?16*(u+recovery):16+15.99*sin(t*.36);
   const frameA=Math.floor(sample),frameB=Math.min(32,frameA+1);
   const track=i=>vec(...clip[frameA][i]).lerp(vec(...clip[frameB][i]),sample-frameA);
   const influence=m?sin(PI*sample/32):1;
   const clinch=grab?1-grab.left/(grab.key==='cast'?14:18):0;
   const lift=grab?.o===p?clinch**2:0,carry=p.thrown?p.thrown/18:0;
   const fall=!p.hp?smooth((110-delay)/25):p.fall?smooth(p.fall/14):p.y?clamp((12-p.vy)/17,0,1):0;
   root.position.set(p.x,40+p.y+lift*49+carry*49-9*fall,p.z);
   root.rotation.set(0,-face*aim,face*(1.55*fall+.52*(lift+carry)*(1-fall)),'YXZ');
   root.scale.set(face,1,face);
   const bounce=sin(t)*[3,4,2,2,2][id]+gait*3*sin(phase*4*PI),
     pelvis=vec(-7+sin(t*.5)*4+drive*(kick?23:8)-wind*8,143+bounce-crouch*.76,
       turn*chamber*13+step*(p.side||0)*face*10),
     chest=offset(pelvis,14+(kick?-53:at==='drive'||at==='surge'||at==='ram'?12:-3)*drive-13*wind-42*hurt+rush*19+duck*.38,
       80-crouch*.24-abs(twist)*5-11*hurt,step*(p.side||0)*face*9);
   if(hurt&&p.hurtLevel==='L')chest.x+=42*hurt;
   if(hurt&&p.hurtLevel==='M'){chest.x+=64*hurt;chest.y-=23*hurt}
   if(at==='burst'){chest.x+=drive*17;chest.y-=wind*18}
   const spine=track(0);
   chest.addScaledVector(vec(spine.x-3,spine.y-45,spine.z+4),influence*.72);
   pelvis.lerp(vec(0,144,0),fall);chest.lerp(vec(-5,224,0),fall);
   blend('hip',pelvis);blend('chest',chest);
   const rotation=vec((-.34-twist*(kick?1:.58))*(1-fall),(-.56-twist)*(1-fall));
   if(!kick)rotation.y-=track(1).x*.011*influence*(1-fall);
   blend('rotation',rotation);
   const hipYaw=rotation.x;
   for(const f of [-1,1]){
     const active=kick&&turn===f,e=active?strike:0,k=active?chamber:0,
       hip=offset(pelvis,-f*17*sin(hipYaw),0,-f*17*cos(hipYaw)),
       travel=Math.min(abs(side),80),first=f*side<0,
       lateral=Math.sign(side)*(80*smooth((travel-(first?0:40))/40)-travel),
       moving=phase<.5?1:-1,
       foot=vec(f*([52,58,52,62,63][id]+shuffle)-6,14+(f===moving?gait*abs(sin(phase*PI*2))*14:0)
         +abs(lateral)*.39,-f*27+lateral);
     if(hurt&&p.hurtLevel==='L'&&f===1)foot.y+=26*hurt;
     if(active){
       foot.lerp(offset(hip,12,-71,-f*(swing?69:22)),k);
       const high=m[2]==='H';
       const reach=Math.min(m[7]-35,Math.max(85,distance(p,opponent)-44));
       foot.lerp(vec(kneeStrike?90:reach,low?38:kneeStrike?78:high?232:149,0),e);
       if(at==='axe'&&u<1){
         const apex=smooth((u-.33)/.44),drop=smooth((u-.77)/.23);
         foot.y+=(244-foot.y)*apex*(1-drop);
         foot.x+=(107-foot.x)*apex*(1-drop)
       }
       if(at==='rise'&&u<1)foot.y+=sin(e*PI)*44;
       if(!low&&!kneeStrike&&at!=='axe'){
         const ankle=track(4);
         ankle.z*=f;
         foot.lerp(ankle.add(pelvis),influence*(1-e)*.54)
       }
     }
     foot.lerp(vec(3+f*5,14+air*(36+f*20),-f*32),fall);
     blend('ankle'+f,foot);
     // Rotate the bend direction with the thigh through a high arc. A fixed
     // pole flips the knee when the ankle passes through the pole direction.
     const knee=joint(hip,foot,vec(hip.y-foot.y,foot.x-hip.x,-f*(42+k*34)),80);
     if(!human){
     limb(shape.thigh,cloth,hip,knee,mass);
     limb(shape.calf,cloth,knee,foot,mass);
     pad(cloth,knee,15*mass,15,14*mass);
     }
     if(!human){
       band(d,hip,knee,.52,.62,21*mass);band(c,hip,knee,.52,.55,21.5*mass)
     }
     const bootWidth=human?12:14.8*mass;
     band(black,knee,foot,.61,1,bootWidth);
     band(c,knee,foot,.62,.66,bootWidth+.6);
     band(l,knee,foot,.7,.72,bootWidth+.5);
     const pitch=-.68*k+(kneeStrike?0:1.16*e);
     const bootRotation=new T.Euler(0,(f===1?.12:-.76)*(1-k)-turn*.87*drive*(kick&&!active?1:0),pitch,'YXZ');
     legs.push({f,hip,knee,foot,bootRotation});
     for(const [geo,color] of [[shape.boot,black],[shape.sole,c]]){
       const boot=part(geo,color,foot,human?.91:1,1,human?.87:1);
       boot.rotation.copy(bootRotation)
     }
     for(let i=0;i<3;i++){
       const lace=vec(11+4*i,10-4*i,0).applyEuler(bootRotation).add(foot);
       pad(i===0?c:'#57596b',lace,3,1.6,8).rotation.copy(bootRotation)
     }
   }

   // A chest frame keeps lapels, neck and shoulders aligned through a cross.
   const yaw=rotation.y,axis=chest.clone().sub(pelvis).normalize(),
     front=vec(cos(yaw),0,-sin(yaw)),across=front.clone().cross(axis).normalize();
   front.crossVectors(axis,across);
   const local=(h,x,z)=>between(pelvis,chest,h).addScaledVector(front,x*mass).addScaledVector(across,z*mass);
   const jacket=id===2?skin:cloth;
   if(!human){
   pad(cloth,pelvis,24*mass,21,32*mass).rotation.y=hipYaw;
   const trunk=part(shape.trunk,jacket,pelvis,mass,pelvis.distanceTo(chest),mass);
   trunk.quaternion.setFromRotationMatrix(new T.Matrix4().makeBasis(front,axis,across));
   for(const [h,height,color] of [[.13,10,black],[.205,2.8,c]]){
     const belt=part(shape.cuff,color,local(h,0,0),24*mass,height,30*mass);
     belt.quaternion.copy(trunk.quaternion)
   }
   part(shape.box,l,local(.13,23,0),4,11,13).quaternion.copy(trunk.quaternion);
   for(const f of [-1,1]){
     if(id===2){
       pad(skin,local(.81,19,f*15),12,14,19).quaternion.copy(trunk.quaternion);
       for(let j=0;j<3;j++)pad(skin,local(.32+j*.13,18+j,f*7),5,7,8).quaternion.copy(trunk.quaternion)
     }else{
       const seam=[local(1.07,-4,f*18),local(.95,21,f*16),local(.75,27,f*11),local(.47,21,f*4),local(.2,20,f*3)];
       for(let j=1;j<seam.length;j++){
         bone(j===1?c:d,seam[j-1],seam[j],j<3?6:4);
         bone(l,seam[j-1].clone().addScaledVector(front,4),seam[j].clone().addScaledVector(front,4),1.2)
       }
       const shoulder=local(.96,-17,f*26),back=local(.7,-24,0);
       bone(d,shoulder,local(.27,-14,f*19),4);
       bone(c,shoulder,back,3.6);
       bone(l,local(.89,-18,f*26),local(.63,-24,0),1.5);
       bone(c,local(.55,-22,0),local(.76,-22,f*17),2.2);
     }
   }
   }
   const head=offset(chest,12-14*hurt+duck*.1,34+2*hurt,0);
   if(!human)bone(skin,local(.94,-3,0),offset(head,-5,-5),14*mass);
   if(id===0||id===4){
     const start=offset(chest,-12,9),middle=offset(start,-33,sin(t)*5+drive*16-10,-9);
     pad(d,offset(chest,2,8),19,7,19);
     bone(c,start,middle,5,3);bone(d,middle,offset(middle,-32,-23+sin(t+1)*8,7),4,3,shape.tip)
   }
   const nod=-.22+.035*sin(t)+hurt*.43-.13*drive+.21*fall;
   const point=(x,y,z=0)=>offset(head,x*cos(nod)-y*sin(nod),x*sin(nod)+y*cos(nod),z);
   if(!human){
   for(const [geo,color] of [[shape.skull,skin],[shape.nose,skin],[shape.hair,hair]]){
     part(geo,color,head).rotation.z=nod
   }
   pad(shade,point(17,-12),1.3,.85,6).rotation.z=nod;
   for(const f of [-1,1]){
     pad(skin,point(-3,-3,16*f),4,6,2.8).rotation.z=nod;
     pad(shade,point(-2,-3,18*f),2,3,1);
     pad('#f8e9dc',point(15.6,0,8*f),2.4,1.7,4.1).rotation.y=-f*.55;
     pad(black,point(17.4,0,8*f),1.3,1.7,1.7);
     bone(black,point(12,4,f*13),point(19,1.6,f*3),1.8);
     bone(hair,point(0,11,16*f),point(2,-5,16*f),4,3,shape.tip);
     if(id===2||id===3)bone(hair,point(1,-9,15*f),point(12,-20,4*f),4);
   }
   }
   if(human){
     if(id===3)part(shape.cuff,c,point(-2,11),22,4,17).rotation.z=nod
   }else if(id===0||id===2){
     for(let j=-1;j<=1;j++)for(let i=0;i<4;i++){
       const a=point(15-i*8,14-abs(j)*3,j*11);
       bone(hair,a,offset(a,-14,13+sin(i*.9)*7-abs(j)*5,j*5),8,7,shape.tip)
     }
   }else if(id===3){
     pad(hair,point(-17,21),13,12,12);
     part(shape.cuff,c,point(-2,10),23,5,20).rotation.z=nod
   }else{
     const tie=point(-21,16),end=offset(tie,-31,-12+sin(t)*6+drive*18);
     pad(d,tie,10);bone(hair,tie,end,11);pad(hair,end,10);
     bone(hair,end,offset(end,-19+sin(t)*9,-49),11,9,shape.tip);
     for(const f of [-1,1])bone(hair,point(10,14,12*f),point(13,-6,15*f),6,5,shape.tip)
   }

   for(const f of [-1,1]){
     const active=m&&!kick&&(throwing||turn===f),e=active?strike:0,
       sh=local(.96,0,-f*(human?34:39)),lead=f===1,
       hand=offset(chest,lead?[70,82,65,86,96][id]:[47,43,40,46,29][id],
         (lead?[13,11,4,0,7][id]:[13,15,9,8,-16][id])+sin(t+.8*f)*3,-f*(lead?28:25));
     const wrist=track(lead?2:6);
     if(!m)hand.lerp(offset(chest,wrist.x+30,wrist.y+32,wrist.z),.43);
     hand.lerp(offset(chest,39+f*6,25+f*7,-f*18),s.cover||0);
     if(p.parry)hand.lerp(offset(chest,61+f*14,-55,-f*15),sin(PI*p.parry/11));
     if(kick)hand.add(vec(-f*27*drive,-(lead?34:10)*drive,-f*29*drive));
     if(active){
       hand.x-=wind*(lead?24:10);
       hand.y+=wind*(at==='lift'?-73:at==='hammer'?64:10);
       const y=at==='lift'?249:m[2]==='H'?242:throwing?185+clinch*47:158;
       const reach=preview?m[7]:Math.min(m[7],Math.max(90,distance(p,opponent)-27));
       hand.lerp(vec(throwing?96:reach-9,y,-f*(throwing?28:6)),e);
       if(hook)hand.z-=f*52*sin(PI*e);
       if(at==='hammer')hand.y+=sin(PI*e)*93
       if(!throwing&&!hook&&at!=='hammer'&&at!=='lift'){
         const target=offset(chest,wrist.x*1.48,wrist.y+17,wrist.z);
         hand.lerp(target,.72*influence*(1-e))
       }
     }else if(m&&!kick)hand.lerp(offset(chest,30,18,-f*24),drive);
     hand.lerp(offset(chest,f*60,-58,-f*61),hurt);
     hand.lerp(offset(chest,3,-100,-f*61),fall);
     blend('hand'+f,hand);
     const pole=vec(-.23,-1+e*(hook?.94:0),-f*(.38+e*.41));
     if(!kick&&!throwing)pole.lerp(track(lead?3:7).sub(wrist.clone().multiplyScalar(.5)).normalize(),.48*influence);
     const elbow=joint(sh,hand,pole,57);
     arms.push({f,sh,elbow,hand});
     if(at==='burst'&&f===-1&&age<m[3]+m[4]){
       for(let j=0;j<11;j++){
         const spin=j*2*PI/11+age*.3;
         pad('!'+(j%2?l:c),offset(hand,cos(spin)*31,sin(spin)*31,cos(spin*2)*22),3+j%3)
       }
     }
     const sleeve=id===1||id===4?cloth:skin;
     if(!human){
     limb(shape.upper,sleeve,sh,elbow,mass);
     pad(sleeve,elbow,11*mass);
     limb(shape.fore,sleeve,elbow,hand,mass);
     }
     if(!human){
       band(d,sh,elbow,.25,.36,18*mass);band(c,sh,elbow,.25,.29,18.5*mass)
     }
     const size=human?.83*mass:mass;
     band(black,elbow,hand,.42,.82,13.4*size);
     band(c,elbow,hand,.49,.65,14*size);
     band(l,elbow,hand,.68,.73,14*size);
     const glove=part(shape.glove,d,hand,size,size,size);
     glove.quaternion.setFromUnitVectors(up,hand.clone().sub(elbow).normalize());
     const knuckles=between(elbow,hand,1.14);
     pad(c,knuckles,13.5*size,10*size,13.5*size).quaternion.copy(glove.quaternion);
     pad(black,offset(hand,5,-4,f*9*size),6,7,5);
     for(let j=-1;j<=1;j++)pad(l,offset(knuckles,j*4,0,-f*13*size),1.6)
   }
   human?.update({pelvis,chest,head,nod,hipYaw,front,axis,across,legs,arms})
 }
}

