// The two sides share geometry and textures but have independent skeletons.
const fighters3D=[];
function duplicateFighter(source){
 const scene=source.scene.clone(),lookup=new Map();
 function link(a,b){lookup.set(a,b);a.children.forEach((child,i)=>link(child,b.children[i]))}
 link(source.scene,scene);
 for(const [a,b] of lookup)if(a.isSkinnedMesh){
   b.skeleton=a.skeleton.clone();
   b.skeleton.bones=a.skeleton.bones.map(v=>lookup.get(v));
   b.bind(b.skeleton,a.bindMatrix)
 }
 return {scene,animations:source.animations}
}
async function loadFighters(files){
 for(const encoded of files){
   const raw=atob(encoded),bytes=new Uint8Array(raw.length);
   for(let i=0;i<raw.length;i++)bytes[i]=raw.charCodeAt(i);
   const file=await new THREE.GLTFLoader().parseAsync(bytes.buffer,'');
   fighters3D.push([new MatchActor(file),new MatchActor(duplicateFighter(file))])
 }
 files.length=0
}
function actorFor(p){return fighters3D[+(p.id===1||p.id===4)]?.[p.i]}
class MatchActor extends FighterPlayer{
 constructor(file){
   super(file,288);
   this.bones={};this.mats=[];
   this.root.traverse(n=>{
     if(n.isBone)this.bones[n.name.replace(/^mixamorig/,'')]=n;
     if(n.isSkinnedMesh){
       n.material=n.material.clone();
       this.mats.push([n,n.material,n.material.color.clone()]);
     }
   });
   this.poseBones=Object.values(this.bones).map(b=>[b,b.quaternion.clone()]);
   this.hips=this.bones.Hips.position.clone();
   this.actions=Object.fromEntries([...this.clips].map(([name,clip])=>{
     const a=this.mixer.clipAction(clip).play();a.paused=true;return [name,a]
   }));
 }
 sample(t,attack,progress=0,weight=0){
   // Restore the previous mixer sample before applying new IK offsets.
   for(const [b,q] of this.poseBones)b.quaternion.copy(q);
   this.bones.Hips.position.copy(this.hips);
   for(const [name,action] of Object.entries(this.actions)){
     const idle=name==='Fighting Idle';
     action.time=idle?t%action.getClip().duration:progress;
     action.setEffectiveWeight(idle?1-weight:name===attack?weight:0)
   }
   this.mixer.update(0);
   for(const [b,q] of this.poseBones)q.copy(b.quaternion);
   this.hips.copy(this.bones.Hips.position)
 }
 show(p,o,preview=false){
   const style=p.id+':'+(p.i&&p.id===o.id)+':'+cfg[11];
   if(this.style!==style){
     this.style=style;
     for(const [node,mat,color] of this.mats){
       mat.color.copy(color);
       if(p.i&&p.id===o.id)mat.color.multiply(new THREE.Color('#83c8ff'));
       else if(p.id>1)mat.color.multiply(new THREE.Color(['','','#e5ff98','#ffc288','#e6acff'][p.id]));
       if(!node.userData.simple)node.userData.simple=new THREE.MeshLambertMaterial({map:mat.map});
       node.userData.simple.color.copy(mat.color);
       node.material=cfg[11]?node.userData.simple:mat
     }
   }
   const aim=preview?.23:p.at&&!tracking.has(p.at)?p.aim:facing(p,o);
   const t=(preview?clock:frame)/60+p.id*.39;
   const gap=p.lockRange&&p.at?p.lockRange:distance(p,o);
   const m=moves[p.at],key=p.at,knee=key==='knee',kick=m?.[1]>2,low=m?.[2]==='L';
   const smooth=x=>{x=clamp(x,0,1);return x*x*(3-2*x)};
   const u=m?Math.min(1,p.age/m[3]):0,v=m?clamp((p.age-m[3]-m[4])/m[5],0,1):0;
   const drive=smooth(u)*(1-smooth(v/.91)),extension=smooth((u-.28)/.72)*(1-smooth(v/.65));
   const wind=sin(PI*u),rear=m?.[1]%2===0;
   const vec=(x=0,y=0,z=0)=>new THREE.Vector3(x,y,z),b=this.bones;
   const flight=p.y&&p.hp?smooth((p.airTime||0)/10):0;
   const float=flight*smooth(p.y/64);
   const fall=!p.hp?smooth((110-delay)/26):p.fall?smooth(p.fall/16):flight;
   const wall=p.splat?sin(PI*p.splat/24):0;
   const plant=m?Math.min(p.stepTravel||0,strides[key][0]):0;
   const weightShift=wind*Math.min(1,plant/21);
   const driveKick=key==='side'||key==='rise'||key==='axe';
   const hook=key==='hook'||key==='rapid';
   const hurt=clamp((p.stun||0)/15,0,1)*(1-fall)*smooth((frame-(p.hitFrame??-10))/3);
   const angle=p.face*(PI/2-aim);
   this.root.rotation.set(0,angle,0);
   this.root.position.set(p.x,p.y,p.z);
   const offset=(x,y,z)=>vec(x,y,z).applyQuaternion(this.root.quaternion);
   const target=(x,y,z)=>offset(x,y,z).add(this.root.position);
   this.sample(t);
   this.root.updateMatrixWorld(true);
   const legs=['Left','Right'].map(side=>({side,foot:this.point(side+'Foot'),
     rotation:b[side+'Foot'].getWorldQuaternion(new THREE.Quaternion())}));
   const idleHips=b.Hips.position.clone();
   if(m){
     // Time-warp the actual hook and knee to their respective impact frames.
     const sample=knee?25+20*u+30*v:20+20*u+10*v;
     const weight=smooth(u*1.9)*(1-smooth(v))*(knee?.96:hook?.86:kick?.19:rear?.16:.42);
     this.sample(t,knee?'Illegal Knee':'Boxing',sample/60,weight);
     b.Hips.position.copy(idleHips)
   }
   if(p.id===1||p.id===4){
     b.Spine2.rotateY(.18*(1-drive));
     b.LeftForeArm.rotateX(-.24*(1-drive));
     b.RightArm.rotateZ(.12*(1-drive))
   }
   const units=this.root.scale.x;
   const {travel=0,gait=0,duck=0,rush=0,side:lateral=0}=p.motion||{};
   // Each half-stride advances one boot. Its partner moves backwards in
   // local space by exactly the distance travelled by the actor.
   const phase=((travel/76+.25)%1+1)%1;
   const stride=(.25-abs(phase-.5))*76*gait;
   const swing=sin(phase*2*PI)*gait;
   const sidePhase=p.step?(22-p.step)/22:0;
   const sidestep=sin(PI*sidePhase);
   const lean=rush*Math.sign(travel);
   const crouch=duck*56;
   b.Hips.position.x-=(sidestep*Math.sign(lateral)*12+(kick?rear?-9:9:0)*drive)/units;
   // The hips lead the shoulders. The chest unwinds later and the head
   // stays trained on the target while the rear heel comes off the floor.
   const load=(rear?-.21:.19)*wind,turn=(rear?.31:-.1)*drive;
   b.Hips.rotateY(turn+load);
   b.Hips.position.y-=(weightShift*9+wall*23+(key==='lift'?wind*23:0))/units;
   b.Hips.position.z+=((knee?36:kick?21:31)*drive-9*wind+lean*13)/units;
   b.Hips.position.y-=(crouch+rush*13+sidestep*17+4*abs(swing)+drive*(low?39:m?.[2]==='M'&&!kick?19:8))/units;
   const twist=(rear?.71:hook?-.58:-.29)*drive-load*.64;
   b.Spine.rotateY(twist*.48);
   b.Spine1.rotateY(twist*.52);
   b.Neck.rotateY(-twist*.7-turn*.8);
   b.Spine.rotateX((kick&&!knee?-.41:.23)*drive+crouch*.005+lean*.21);
   b.Spine2.rotateY(swing*.09);
   b.Spine1.rotateZ(sidestep*Math.sign(lateral)*.17+(rear?.13:-.13)*wind);
   if(driveKick)b.Spine.rotateZ((rear?-.24:.24)*drive);
   if(key==='lift')b.Spine.rotateX(.29*wind-.34*drive);
   if(wall)b.Spine.rotateX(.53*wall);
   if(float){
     b.Spine.rotateX(.37*float);
     b.Spine2.rotateZ(.29*float);
     b.Head.rotateX(.28*float)
   }
   if(hurt){
     const h=p.hurtLevel;
     b.Spine.rotateX((h==='M'?.65:h==='L'?.25:-.33)*hurt);
     b.Head.rotateX((h==='H'?-.48:.18)*hurt);
     b.Spine2.rotateY(.38*hurt)
   }
   this.root.updateMatrixWorld(true);
   for(const {side,foot,rotation} of legs){
     const left=side==='Left',f=left?1:-1;
     const striking=kick&&(knee?!left:left!==rear);
     if(striking){
       if(knee){
         // Raise the captured knee to meet an airborne target.
         thighLift(b.RightUpLeg,b.RightLeg,offset(0,Math.min(52,17+o.y*.4)*extension,0));
         continue
       }
       const chamber=smooth(u/.58)*(1-smooth((v-.22)/.7));
       const reach=Math.min(m[7]-28,Math.max(80,gap-29));
       const height=low?42:m[2]==='H'?228:169+Math.min(18,o.y*.26);
       foot.lerp(target(f*39,low?47:94,24),chamber);
       foot.lerp(target(0,height,reach),extension);
       if(key==='axe'&&u<1)foot.y+=sin(PI*extension)*119;
       if(tracking.has(key))foot.add(offset(f*65*sin(PI*extension),0,0));
       rotation.premultiply(new THREE.Quaternion().setFromAxisAngle(offset(1,0,0),-.68*extension));
     }else{
       const stepLift=Math.max(0,f*swing)*(13+10*rush);
       const evadeLift=Math.max(0,-f*Math.sign(lateral)*sin(2*PI*sidePhase))*22;
       // The lead boot takes the step first. Keep the rear boot planted
       // until the hips pass through, then collect it under the center.
       const collect=m?smooth((u-.57)*1.5+.48*v):0;
       const beat=m?smooth(u/.72):0;
       const shift=left?Math.min(15,plant*.36)*sin(PI*beat)+6*drive:
         -Math.min(31,plant)*(1-collect);
       const catchUp=p.momentum?.follow?sin(PI*p.momentum.age/p.momentum.duration):0;
       const lift=left?sin(PI*beat)*Math.min(17,plant*1.5):
         sin(PI*collect)*10+catchUp*6;
       const recoil=hurt*(left?p.hurtLevel==='L'?27:8:0);
       const pivot=kick?drive*(driveKick?.85:.48):rear&&!left?.42*drive:0;
       if(pivot)rotation.premultiply(new THREE.Quaternion().setFromAxisAngle(offset(0,1,0),-f*pivot));
       foot.add(offset(f*sidestep*21,stepLift+evadeLift+lift+recoil,f*stride+shift+(left?1:-1)*hurt*12))
     }
     if(fall)foot.lerp(target(31*f,14+(60+f*17)*float,-10+7*f+(61+f*33)*float),fall);
     const thigh=b[side+'UpLeg'],shin=b[side+'Leg'],ankle=b[side+'Foot'];
     const pole=striking?offset(f*.75,extension,1-extension):offset(f*.38,0,1);
     solveChain(thigh,shin,ankle,foot,pole,rotation)
   }
   const compact=smooth((219-distance(p,o))/101);
   for(const side of ['Left','Right']){
     const left=side==='Left',f=left?1:-1;
     const hand=this.point(side+'Hand');
     const active=m&&!kick&&(left!==rear||m[2]==='T');
     // Retract the lead glove in tight quarters, leaving room for both
     // fighters' knuckles. A strike can still extend through the guard.
     const tuck=left?compact*(1-drive):0;
     if(tuck)hand.lerp(target(24,229-crouch,35),tuck);
     if(active){
       const high=m[2]==='H'||key==='lift';
       const reach=Math.min(m[7]-12,gap-25);
       const height=high?239:m[2]==='T'?191:165;
       const aimPoint=target(f*(m[2]==='T'?21:5),height,reach);
       if(p.airAim){
         const local=p.airAim.clone().sub(this.root.position).applyQuaternion(this.root.quaternion.clone().invert());
         aimPoint.lerp(target(clamp(local.x,-25,25),clamp(local.y-5,125,240),clamp(local.z-16,64,reach)),smooth(u/.82))
       }
       hand.lerp(aimPoint,extension);
       if(key==='lift')hand.y-=wind*64;
       if(key==='hammer')hand.y+=wind*76;
       if(hook)hand.add(offset(f*wind*42,0,0))
     }
     const cover=(p.motion?.cover||0)*(1-extension);
     if(cover)hand.lerp(target(f*20,241-crouch+f*6,37+f*6-compact*7),cover);
     if(p.parry)hand.lerp(target(f*26,129,66),sin(p.parry*PI/11));
     if(hurt)hand.lerp(target(f*73,139,12),hurt);
     const balance=kick&&!knee&&(left===rear)?drive:0;
     if(balance)hand.lerp(target(f*68,172,-59),balance*.87);
     if(fall)hand.lerp(target(f*81,109+(48+f*31)*float,1+18*float),fall);
     if(tuck||active||cover||hurt||p.parry||fall||balance){
       solveChain(b[side+'Arm'],b[side+'ForeArm'],b[side+'Hand'],hand,offset(f*.55,-1,-.23))
     }
   }
   const lifted=grab?.o===p?(1-grab.left/(grab.key==='cast'?14:18))**2:p.thrown?p.thrown/18:0;
   if(fall||lifted){
     // Pivot the airborne silhouette near the pelvis. Its spin follows
     // vertical speed and does not restart at the next juggle hit.
     const a=fall*1.57+lifted*.59+float*(p.pitch||0);
     this.root.position.add(offset(0,0,fall*(104+float*24)));
     this.root.rotation.set(-a,angle,0,'YXZ');
     this.root.position.y+=fall*34+float*76+lifted*70
   }
   this.root.updateMatrixWorld(true)
 }
 // Briefly blend a cancelled move into its follow-up. Simulation samples
 // show() directly, so render frequency can never affect contact tests.
 display(p,o,preview){
   this.show(p,o,preview);
   if(preview){this.last=null;return}
   if(this.last!==p){
     this.previous=this.poseBones.map(([bone])=>[bone,bone.quaternion.clone(),bone.quaternion.clone()]);
     this.last=p;this.from=null
   }else if(p.at!==this.lastMove){
     this.from=frame;
     for(const [,last,start] of this.previous)start.copy(last)
   }
   this.lastMove=p.at;
   const blend=this.from===null||activeFrame(p)?1:clamp((frame-this.from+1)/6,0,1);
   for(const [bone,last,start] of this.previous){
     if(blend<1)bone.quaternion.slerp(start,1-blend);
     last.copy(bone.quaternion)
   }
   this.root.updateMatrixWorld(true)
 }
 point(name){return this.bones[name].getWorldPosition(new THREE.Vector3())}
}
// Two-bone corrections preserve bone lengths and the captured bend direction.
function thighLift(thigh,knee,lift){
 if(lift.y>.01)turnTo(thigh,knee,knee.getWorldPosition(new THREE.Vector3()).add(lift))
}
function turnTo(parent,end,target){
 const start=parent.getWorldPosition(new THREE.Vector3());
 const q=new THREE.Quaternion().setFromUnitVectors(
   end.getWorldPosition(new THREE.Vector3()).sub(start).normalize(),target.clone().sub(start).normalize());
 const base=parent.parent.getWorldQuaternion(new THREE.Quaternion());
 parent.quaternion.premultiply(base.clone().invert().multiply(q).multiply(base));
 parent.updateMatrixWorld(true)
}
function solveChain(a,b,c,target,pole,fixed){
 const pos=node=>node.getWorldPosition(new THREE.Vector3());
 const start=pos(a),joint=pos(b),end=pos(c);
 const len1=start.distanceTo(joint),len2=joint.distanceTo(end);
 const dir=target.clone().sub(start);
 const d=clamp(dir.length(),abs(len1-len2)+.1,len1+len2-.1);
 dir.normalize();target.copy(start).addScaledVector(dir,d);
 const bend=joint.sub(start);
 bend.addScaledVector(dir,-bend.dot(dir)).normalize();
 if(pole){
   pole.addScaledVector(dir,-pole.dot(dir)).normalize();
   bend.lerp(pole,.8).normalize()
 }
 const along=(len1*len1-len2*len2+d*d)/(2*d);
 turnTo(a,b,start.addScaledVector(dir,along).addScaledVector(bend,Math.sqrt(Math.max(0,len1*len1-along*along))));
 turnTo(b,c,target);
 if(fixed)c.quaternion.copy(b.getWorldQuaternion(new THREE.Quaternion()).invert().multiply(fixed));
 c.updateMatrixWorld(true)
}
// Sample the opponent's tumbling pose on simulation ticks. Aim straight
// punches at the nearest reachable joint, without steering the root or
// changing the move's range, side-step tolerance or active window.
function trackAirTarget(p,o){
 if(!p.at||p.hit)return;
 const m=moves[p.at],other=actorFor(o);
 p.airAim=null;
 if(p.age===1)p.airJoint=null;
 if(!other||o.y<=0||m[1]>2||m[2]==='T'||p.age>m[3]+m[4])return;
 other.show(o,p);
 if(p.airJoint){p.airAim=other.point(p.airJoint);return}
 const desired=new THREE.Vector3(o.x-29*p.face,m[2]==='H'?225:165,o.z);
 let nearest=Infinity;
 for(const name of ['Hips','Spine1','Spine2','LeftUpLeg','RightUpLeg','LeftLeg','RightLeg']){
   const q=other.point(name),score=q.distanceToSquared(desired);
   if(score<nearest){
     p.airAim=q;nearest=score;
     if(p.age>=m[3]*.68)p.airJoint=name
   }
 }
}
function attackVolume(p,o){
 const m=moves[p.at],actor=actorFor(p);
 if(!m||!actor)return null;
 actor.show(p,o);
 const ankle=m[1]>2,knee=p.at==='knee',side=knee||m[1]%2===0?'Right':'Left';
 const joint=side+(knee?'Leg':ankle?'Foot':'Hand');
 const point=actor.point(joint);
 if(!knee){
   const end=actor.point(side+(ankle?'ToeBase':'HandMiddle1'));
   point.lerp(end,.83)
 }
 const radius=knee?38:ankle?31:24;
 return {point,radius,joint}
}
function bodyVolume(p){
 const airborne=p.y?clamp((p.airTime||0)/10,0,1):0;
 return {x:p.x,z:p.z,low:p.y+25+42*airborne,high:p.y+(p.crouch?164:248)-72*airborne,radius:43}
}
function overlaps(hit,body){
 const q=hit.point;
 return Math.hypot(q.x-body.x,q.z-body.z,q.y-clamp(q.y,body.low,body.high))<=hit.radius+body.radius
}
