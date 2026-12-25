// Run offline, on the actual skin. Only leg rotations are changed.
// Toe pivots stay in place as the heel rolls with the original performance.
import T from '../three.min.js';
import assert from 'node:assert/strict';
globalThis.THREE=T;
await import('../assets/vendor/GLTFLoader.js');

async function openRig(bytes){
  const end=20+bytes.readUInt32LE(12);
  const doc=JSON.parse(bytes.subarray(20,end));
  // The offline skinning pass does not need a browser image decoder.
  const copy=Buffer.from(bytes);
  const head={...doc,materials:doc.materials.map(()=>({})),textures:[],images:[]};
  copy.fill(32,20,end);Buffer.from(JSON.stringify(head)).copy(copy,20);
  const {scene,animations}=await new T.GLTFLoader().parseAsync(copy.buffer.slice(copy.byteOffset,copy.byteOffset+copy.length),'');
  const mesh=scene.getObjectsByProperty('isSkinnedMesh',true).sort((a,b)=>b.geometry.attributes.position.count-a.geometry.attributes.position.count)[0];
  const clip=animations[0],mixer=new T.AnimationMixer(scene);
  assert.equal(clip.name,'Fighting Idle');
  const frames=Math.round(clip.duration*60);
  const action=mixer.clipAction(clip).setLoop(T.LoopOnce,1);
  action.clampWhenFinished=true;action.play();
  const pos=mesh.geometry.attributes.position;
  const legs=['Left','Right'].map((side,s)=>{
    const bone=suffix=>mesh.skeleton.getBoneByName('mixamorig'+side+suffix);
    const sole=[];
    for(let i=0;i<pos.count;i++)if(pos.getY(i)<.09&&Number(pos.getX(i)<0)===s)sole.push(i);
    assert.ok(sole.length);
    return {hip:bone('UpLeg'),knee:bone('Leg'),ankle:bone('Foot'),toe:bone('ToeBase'),sole,anchor:new T.Vector3()}
  });
  const seek=i=>{
    action.paused=false;
    mixer.setTime(Math.min(i/60,clip.duration));
    scene.updateMatrixWorld(true);
  };
  const v=new T.Vector3();
  const lowest=leg=>{
    let y=Infinity;
    for(const j of leg.sole)y=Math.min(y,mesh.getVertexPosition(j,v).y);
    return y
  };
  function output(bone){
    const {channels,samplers}=doc.animations[0];
    const c=channels.find(({target:t})=>t.path==='rotation'&&doc.nodes[t.node].name.replace(':','')===bone.name);
    const a=doc.accessors[samplers[c.sampler].output],view=doc.bufferViews[a.bufferView];
    assert.equal(a.count,frames+1);assert.equal(a.type,'VEC4');assert.equal(a.componentType,5126);
    return new Float32Array(bytes.buffer,bytes.byteOffset+end+8+view.byteOffset+(a.byteOffset||0),4*a.count)
  }
  return {mesh,clip,frames,legs,seek,lowest,output};
}
const world=b=>b.getWorldPosition(new T.Vector3());
const rot=b=>b.getWorldQuaternion(new T.Quaternion());
function align(b,child,target){
  const p=world(b);
  const delta=new T.Quaternion().setFromUnitVectors(world(child).sub(p).normalize(),target.clone().sub(p).normalize());
  b.quaternion.copy(rot(b.parent).invert().multiply(delta).multiply(rot(b)));
  b.updateMatrixWorld(true)
}
function plant({hip,knee,ankle},goal,orientation){
  const a=world(hip),b=world(knee),c=world(ankle);
  const upper=a.distanceTo(b),lower=b.distanceTo(c),distance=goal.distanceTo(a);
  assert.ok(distance<upper+lower,'Unreachable boot target');
  const dir=goal.clone().sub(a).normalize();
  const bend=b.sub(a);bend.addScaledVector(dir,-bend.dot(dir)).normalize();
  const along=(upper**2-lower**2+distance**2)/(2*distance);
  const pole=a.addScaledVector(dir,along).addScaledVector(bend,Math.sqrt(Math.max(0,upper**2-along**2)));
  align(hip,knee,pole);align(knee,ankle,goal);
  ankle.quaternion.copy(rot(knee).invert().multiply(orientation));
  ankle.updateMatrixWorld(true)
}
export async function plantIdle(bytes){
  const {frames,legs,seek,lowest,output}=await openRig(bytes);
  for(let i=0;i<frames;i++){
    seek(i);
    for(const leg of legs)leg.anchor.addScaledVector(world(leg.toe),1/frames)
  }
  const tracks=legs.flatMap(l=>[l.hip,l.knee,l.ankle]).map(b=>[b,output(b)]);
  for(let i=0;i<frames;i++){
    seek(i);
    for(const leg of legs){
      const target=world(leg.ankle),offset=leg.anchor.clone().sub(world(leg.toe)),orientation=rot(leg.ankle);
      offset.y=-lowest(leg);
      plant(leg,target.add(offset),orientation);
      target.y-=lowest(leg);
      plant(leg,target,orientation)
    }
    for(const [bone,out] of tracks){
      const q=bone.quaternion;
      if(i&&q.dot(new T.Quaternion().fromArray(out,4*i-4))<0)q.set(-q.x,-q.y,-q.z,-q.w);
      q.toArray(out,4*i)
    }
  }
  for(const [,out] of tracks)out.set(out.subarray(0,4),4*frames)
}
export async function validateIdle(bytes){
  const {mesh,clip,frames,legs,seek,lowest}=await openRig(bytes);
  let drift=0,gap=0,wristDistance=Infinity,loopError=0,maxStep=0;
  let first,previous;
  for(let i=0;i<=frames;i++){
    seek(i);
    for(const leg of legs){
      const p=world(leg.toe);p.y=0;
      if(i===0)leg.anchor.copy(p);
      drift=Math.max(drift,p.distanceTo(leg.anchor));
      gap=Math.max(gap,Math.abs(lowest(leg)))
    }
    const hands=['Left','Right'].map(side=>world(mesh.skeleton.getBoneByName('mixamorig'+side+'Hand')));
    wristDistance=Math.min(wristDistance,hands[0].distanceTo(hands[1]));
    const pose=mesh.skeleton.bones.map(world);
    if(i===0)first=pose;
    if(previous)pose.forEach((p,j)=>{maxStep=Math.max(maxStep,p.distanceTo(previous[j]))});
    if(i===frames)pose.forEach((p,j)=>{loopError=Math.max(loopError,p.distanceTo(first[j]))});
    previous=pose
  }
  console.log({frames:frames+1,channels:clip.tracks.length,drift,gap,wristDistance,loopError,maxStep});
  assert.ok(drift<.001&&gap<.001&&loopError<.001&&wristDistance>.24&&maxStep<.06)
}
