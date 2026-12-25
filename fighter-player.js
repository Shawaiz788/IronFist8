// Shared rig player. Transform the outer group to position a fighter in the arena.
// The skeleton, skinned mesh, textures and keyframes all come from the GLB.
class FighterPlayer {
  static async load(source, height=1.8) {
    const loader=new THREE.GLTFLoader();
    const file=typeof source==='string'
      ? await loader.loadAsync(source)
      : await loader.parseAsync(source,'');
    return new FighterPlayer(file,height);
  }
  constructor({scene,animations},height) {
    this.root=new THREE.Group();
    this.root.add(scene);
    this.mesh=scene.getObjectByProperty('isSkinnedMesh',true);
    if(!this.mesh)throw new Error('The fighter has no skinned mesh.');
    scene.updateMatrixWorld(true);
    const bounds=new THREE.Box3().setFromObject(scene,true);
    const scale=height/(bounds.max.y-bounds.min.y);
    this.root.scale.setScalar(scale);
    scene.traverse(node=>{
      if(!node.isSkinnedMesh)return;
      node.castShadow=true;
      node.frustumCulled=false;
    });
    this.mixer=new THREE.AnimationMixer(scene);
    this.clips=new Map(animations.map(clip=>[clip.name,clip]));
  }
  play(name) {
    const clip=this.clips.get(name);
    if(!clip)throw new Error('Missing animation '+name);
    const next=this.mixer.clipAction(clip);
    if(next===this.action)return;
    next.reset().play();
    if(this.action)next.crossFadeFrom(this.action,.1,false);
    this.action=next;
    this.mixer.update(0);
  }
  tick(seconds) {
    this.mixer.update(seconds);
    this.root.updateMatrixWorld(true);
  }
}
