import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';
import assert from 'node:assert/strict';
import THREE from './three.min.js';
// Exercise the actual fixed-step logic without a renderer or third-party packages.
const script = readFileSync(new URL('index.html', import.meta.url),'utf8').split('<script>')[1].split('</script>')[0];
const element={style:{},classList:{toggle(){}},getContext(){return {}},append(){}};
const context={
  document:{querySelector:()=>element,createElement:()=>({...element,style:{}})},
  window:{addEventListener(){}},playClip(){},assert,console,THREE
};
function verify(){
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
 console.log('Passed all five drills');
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
 reset();delay=0;F[1].x=1200;F[0].x=1040;run(20,'DB');assert.ok(F[1].splat>0,'wall splat');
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
       if(!p.at&&distance(p,o)<166)run(1,'F');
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
const rig=readFileSync(new URL('rig.js',import.meta.url),'utf8');
runInNewContext(rig+'\n'+script.slice(0,script.lastIndexOf('saveConfig();change('))+'\n('+verify.toString()+')()',context);
