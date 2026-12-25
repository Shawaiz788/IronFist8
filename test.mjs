import { readFileSync, existsSync } from 'node:fs';
import { runInNewContext } from 'node:vm';
import assert from 'node:assert/strict';
import THREE from './three.min.js';
// Exercise the actual fixed-step logic without a renderer or third-party packages.
const script = readFileSync(new URL('index.html', import.meta.url),'utf8').split('<script>')[1].split('</script>')[0];
const element={style:{},classList:{toggle(){}},getContext(){return {}},append(){}};
const context={
  document:{querySelector:()=>element,createElement:()=>({...element,style:{}})},
  window:{addEventListener(){}},playClip(){},assert,console,THREE,atob,
  Uint8Array,Uint16Array,Int8Array,Float32Array
};
function verify(){
 for(const file of models)fighters3D.push([new MatchActor(file),new MatchActor(duplicateFighter(file))]);
 let seed=931;
 Math.random=()=> (seed=seed*16807%2147483647)/2147483647;
 const run=(n,key='')=>{
   for(const letter of key)taps.add('Key'+letter);
   for(let i=0;i<n;i++){tick();taps.clear()}
 };
 const hold=(key)=>down.add('Key'+key);
 const waitFor=(test,n=200)=>{
   while(!test()&&n-->0)run(1);
   assert.ok(test(),'timed out on '+String(test))
 };
 assert.deepEqual(commandPages().flat().map(row=>row[1]).sort(),Object.keys(moves).sort());
 fieldGuide('menu');act('left');assert.equal(guide,guideTabs.length-1);
 act('right');assert.equal(guide,0);act('back');assert.equal(state,'menu');
 select(2);act('ok');
 assert.equal(state,'fight');
 // Exercise the same pose solver as WebGL without allocating a renderer.
 const T=THREE,shape={...fighterShapes(T),pad:{},box:{},tip:{},bone:{}};
 let parts=[],pool=[],count=0;
 const pose=buildRig(T,new T.Scene(),(parent,geo,color,x,y,z,w,h,d)=>{
   const obj=pool[count]??=new T.Object3D();
   count++;
   obj.position.set(x,y,z);obj.scale.set(w,h,d);obj.rotation.set(0,0,0);
   if(geo===shape.sole||geo===shape.glove||geo===shape.fore||geo===shape.calf)parts.push(obj.position.clone());
   return obj
 },shape);
 for(let id=0;id<5;id++)for(const [at,m] of Object.entries(moves)){
   const p={...F[id%2],id,at},o={...F[1-id%2],x:p.x+p.face*m[7]};
   let last;
   for(p.age=0;p.age<=m[3]+m[4]+m[5];p.age++){
     frame++;parts=[];count=0;pose(p,o);
     for(let j=0;j<count;j++){
       pool[j].updateMatrix();
       assert.ok(pool[j].matrix.elements.every(Number.isFinite),at+' frame '+p.age)
     }
     if(last)parts.forEach((v,i)=>{
       // A joint jumping a whole forearm length in one tick signals a pole flip.
       assert.ok(v.distanceTo(last[i])<57,`joint jump ${id} ${at} frame ${p.age} part ${i}`)
     });
     const supportHeight=40+Math.min(parts[1].y,parts[3].y);
     assert.ok(Math.abs(supportHeight-14)<.01,`unplanted stance ${id} ${at} frame ${p.age}`);
     last=parts;
   }
 }
 console.log('Passed pose checks for all five fighters and',Object.keys(moves).length,'moves');
 // Validate the imported skin matrices as well as the lightweight pose rig.
 const scene=new T.Scene();
 shape.human=true;
 const humanPose=buildRig(T,scene,()=>pool[0],shape);
 for(let id=0;id<5;id++){
   const p={...F[id%2],id},o={...F[1-id%2],x:p.x+p.face*170};
   for(const [at,m] of Object.entries(moves)){
     p.at=at;
     for(const age of [1,Math.ceil(m[3]/2),m[3],m[3]+m[4]+5]){
       p.age=age;frame+=6;humanPose(p,o);scene.updateMatrixWorld();
       const mesh=scene.children[0].children[0];
       assert.ok(mesh.isSkinnedMesh&&mesh.geometry.index.count>100000);
       mesh.skeleton.update();
       assert.ok(mesh.skeleton.boneMatrices.every(Number.isFinite),at+' skin matrices');
       for(let i=0;i<mesh.geometry.attributes.position.count;i+=401){
         const point=mesh.getVertexPosition(i,new T.Vector3());
         assert.ok(point.length()<390,at+' vertex '+i)
       }
     }
   }
 }
 console.log('Passed skinned mesh checks');
 select(0);act('ok');
 for(const id of [0,1])for(const side of [0,1]){
   sel=[id,1-id];
   for(const [at,m] of Object.entries(moves)){
     reset();delay=0;
     const p=F[side],o=F[1-side];
     o.x=p.x+p.face*Math.min(135,m[7]);
     Object.assign(p,{at,age:m[3]-1,aim:0});
     assert.equal(contact(p,o),undefined);
     const start=p.x;
     for(p.age=1;p.age<=m[3];p.age++)stepIntoStrike(p,o);
     assert.ok((p.x-start)*p.face>0,at+' advances');
     for(p.age=m[3];p.age<m[3]+m[4];p.age++){
       const hit=contact(p,o);
       assert.ok(hit,at+' should connect '+JSON.stringify(attackVolume(p,o)));
       if(models.length)assert.ok(hit.point.isVector3)
     }
     assert.equal(contact(p,o),undefined)
   }
 }
 console.log('Passed active windows and travel',models.length,'Mixamo models');
 // Measure world travel from the same separation on either side. All
 // follow-up commands are button taps, without directional movement.
 const pressureSeed=seed;
 for(const id of [0,1])for(const side of [0,1]){
   sel=[id,1-id];
   for(const air of [false,true]){
     reset();delay=0;F[0].x=570;F[1].x=710;
     const p=F[side],o=F[1-side],start=p.x;
     const sequence=air?[[3,5],[4],[5],[6],[7]]:[[4],[5],[6],[7]];
     let last=start;
     for(const [n,buttons] of sequence.entries()){
       for(const button of buttons)taps.add(keys[side][button]);
       run(1);
       waitFor(()=>p.hit&&freeze>0);
       assert.equal(o.combo,n+1,'connected strike '+(n+1));
       if(models.length&&air&&(n===1||n===2)){
         assert.ok(p.airAim,'a juggle punch targets a bone');
         const hit=attackVolume(p,o);
         assert.ok(hit.point.distanceTo(p.airAim)<=hit.radius+22,'air punch contact')
       }
       assert.ok(p.face*(p.x-last)>6,'advancing strike '+(n+1));
       last=p.x;
       if(air&&n>0)assert.ok(o.y>0,'aerial catch '+(n+1));
       run(freeze);assert.equal(p.x,last,'hold position during hitstop');
       run(2)
     }
     run(40);
     const travel=p.face*(p.x-start);
     assert.ok(travel>(air?255:195)&&travel<330,'combo travel '+travel);
     assert.ok(F[1].x-F[0].x>150,'finisher opens space');
     if(!id&&!side)console.log(air?'Air':'Ground','travel',Math.round(travel))
   }
 }
 sel=[0,1];reset();delay=0;F[1].x=F[0].x+140;
 down.add('ArrowRight');run(10,'F');assert.ok(F[0].guarded);
 const atGuard=F[0].x;run(14);assert.equal(F[0].x,atGuard,'no follow on block');down.clear();
 reset();delay=0;const atMiss=F[0].x;
 run(24,'F');assert.equal(F[1].hp,160);
 assert.ok(abs(F[0].x-atMiss-strides.jab[0])<.01,'no follow on whiff');
 seed=pressureSeed;
 const beforeFootwork=seed;
 sel=[0,1];reset();delay=0;
 const walk=F[0],rival=F[1],model=actorFor(walk);
 hold('D');run(7);assert.equal(walk.motion.state,'WALK FORWARD');
 if(model){
   model.show(walk,rival);
   const anchor=model.point('LeftToeBase');
   run(4);model.show(walk,rival);
   assert.ok(anchor.distanceTo(model.point('LeftToeBase'))<2,'planted left toe');
 }
 down.clear();hold('A');run(4);assert.equal(walk.motion.state,'WALK BACK');
 hold('S');run(6);assert.equal(walk.motion.state,'LOW BLOCK');
 down.clear();hold('S');run(1);assert.equal(walk.motion.state,'CROUCH');
 down.clear();run(2,'D');run(2,'D');assert.equal(walk.motion.state,'DASH');
 run(10);run(3,'W');assert.equal(walk.motion.state,'SIDESTEP');
 run(30);assert.equal(walk.motion.state,'IDLE');
 reset();delay=0;F[0].x=500;F[1].x=645;
 run(10,'F');assert.equal(freeze,6);
 const age=F[0].age;run(6);assert.equal(F[0].age,age);
 hold('D');for(let i=0;i<200;i++){run(1);assert.ok(F[1].x-F[0].x>=111.99)}
 down.clear();
 seed=beforeFootwork;
 console.log('Passed footwork, hitstop and separation');
 sel=[0,1];select(2);act('ok');
 reset();
 drill(1);run(10,'F');run(20,'G');run(32,'V');
 assert.ok(cleared,'jab, cross, knee');
 drill(2);run(16,'SG');run(32,'F');
 assert.ok(cleared,'air combo');
 drill(3);run(64);hold('S');hold('D');run(10);
 assert.ok(cleared,'low parry');
 drill(4);run(58);run(17,'W');
 assert.ok(cleared&&F[0].hp===160,'sidestep');
 drill(5);hold('A');waitFor(()=>F[0].block>0);
 waitFor(()=>F[0].block===2);down.clear();run(20,'F');
 assert.ok(cleared,'block punish');
 drill(6);run(27,'SG');run(19,'F');run(21,'G');run(23,'V');run(22,'B');
 assert.ok(cleared&&F[1].combo===5,'five-hit air carry');
 console.log('Passed all six drills');
 drill(0);
 for(let i=0;i<5;i++){
   sel[0]=i;reset();run(1,'AG');assert.equal(F[0].at,backMoves[i]);
   reset();run(1,'T');assert.equal(F[0].at,specials[i]);
 }
 reset();F[0].meter=100;run(16,'T');assert.equal(F[0].meter,0);assert.ok(F[1].hp<160);
 reset();practice=1;run(15,'F');assert.equal(F[1].hp,160);
 reset();practice=2;run(20,'SV');assert.equal(F[1].hp,160);
 select(0);act('ok');delay=0;F[1].x=F[0].x+114;
 run(12,'R');assert.ok(grab);run(1,'J');assert.equal(grab,null);assert.equal(F[1].hp,160);
 reset();delay=0;F[1].x=F[0].x+114;run(36,'R');assert.ok(F[1].hp<160);
 reset();delay=0;F[1].x=F[0].x+150;run(3,'B');taps.add('ArrowUp');run(16);assert.ok(F[1].hp<160,'tracking');
 reset();delay=0;F[1].x=F[0].x+150;run(3,'G');taps.add('ArrowUp');run(16);assert.equal(F[1].hp,160,'straight attack');
 reset();delay=0;F[1].x=1200;F[0].x=1040;run(20,'DB');assert.ok(F[1].x<1208,'no teleport on wall hit');
 waitFor(()=>F[1].splat>0);assert.ok(abs(F[1].x-1208)<.01,'wall splat');
 pauseGame();let before=frame;run(50);assert.equal(frame,before);fieldGuide('pause');act('back');assert.equal(state,'pause');pauseGame();
 console.log('Passed specials, guard, throws, sidestepping, wall stun, pause');
 sel=[0,1];select(1);act('ok');
 for(let b=0;b<4;b++){
   assert.equal(bout,b);
   // A simple player that approaches and uses a four-button string.
   let ticks=0;
   while(state==='fight'&&ticks++<20000){
     const [p,o]=F;
     if(distance(p,o)>150)hold('D');else down.clear();
     if(!delay&&!freeze&&!p.stun&&!p.block&&!p.y&&!p.fall){
       if(!p.at&&distance(p,o)<184)run(1,'F');
       else if(p.hit&&p.age===moves[p.at]?.[3]+2)run(1,({jab:'G',cross:'V',knee:'B'})[p.at]||'');
       else run(1);
     }else run(1);
     for(const f of F)assert.ok(Number.isFinite(f.x)&&Math.abs(f.z)<=160&&f.hp>=0)
   }
   console.log('Bout',b+1,roster[sel[1]].name,wins,ticks,'ticks');
   assert.equal(state,'end');
   assert.equal(wins[0],goal);
   act('ok')
 }
 assert.equal(state,'menu');assert.ok(score>=4000);
 cfg[1]=0;select(1);act('ok');run(1500);assert.equal(state,'end');assert.equal(wins[1],1);
 act('ok');assert.equal(state,'fight');assert.equal(bout,0);
 console.log('Passed arcade run and retry')
}
const rig=['moves.js','guide.js','fighter-player.js','match.js','bodies.js','human.js','capture.js','rig.js'].map(f=>readFileSync(new URL(f,import.meta.url),'utf8')).join('\n');
context.models=[];
if(existsSync('assets/models/match.js')&&!process.argv.includes('--fallback')){
 globalThis.THREE=THREE;await import('./assets/vendor/GLTFLoader.js');
 const raw=readFileSync('assets/models/match.js','utf8');
 const files=JSON.parse(raw.slice(raw.indexOf('['),raw.lastIndexOf(']')+1));
 for(const file of files){
   const buf=Buffer.from(file,'base64'),end=20+buf.readUInt32LE(12);
   const doc=JSON.parse(buf.subarray(20,end));
   doc.materials=doc.materials.map(()=>({}));delete doc.images;delete doc.textures;
   buf.fill(32,20,end);buf.write(JSON.stringify(doc),20);
   context.models.push(await new THREE.GLTFLoader().parseAsync(buf.buffer.slice(buf.byteOffset,buf.byteOffset+buf.length),''))
 }
}
runInNewContext(rig+'\n'+script.slice(0,script.lastIndexOf('saveConfig();change('))+'\n('+verify.toString()+')()',context);
