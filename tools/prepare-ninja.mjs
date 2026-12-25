// One-time asset preparation on Windows, outside the game's browser build.
// npm install --prefix builds/loader --no-audit --no-fund fbx2gltf@0.9.7-p1 sharp@0.33.5
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import sharp from '../builds/loader/node_modules/sharp/lib/index.js';
import assert from 'node:assert/strict';
const tmp='builds/loader';
if(!process.argv.includes('--reuse')){
  for(const [src,name] of [['Ch24_nonPBR','ninja'],['Fighting Idle','guard']]){
    execFileSync(tmp+'/node_modules/fbx2gltf/bin/Windows_NT/FBX2glTF.exe',
      ['--binary','--anim-framerate','bake60','--fbx-temp-dir',tmp,'-i',src+'.fbx','-o',tmp+'/'+name],{stdio:'inherit'});
  }
}
function load(name){
  const bytes=readFileSync(tmp+'/'+name+'.glb'),end=20+bytes.readUInt32LE(12);
  const doc=JSON.parse(bytes.subarray(20,end));
  const bin=bytes.subarray(end+8);
  return {doc,parts:doc.bufferViews.map(v=>bin.subarray(v.byteOffset||0,(v.byteOffset||0)+v.byteLength))};
}
const {doc,parts}=load('ninja'),idle=load('guard');
const names=doc.nodes.map(n=>n.name);
const animation=idle.doc.animations[0];
animation.name='Fighting Idle';
for(const {target} of animation.channels){
  const bone=idle.doc.nodes[target.node].name;
  target.node=names.indexOf(bone);
  assert.ok(target.node>=0,'No matching bone for '+bone);
}
for(const sampler of animation.samplers){
  sampler.input+=doc.accessors.length;
  sampler.output+=doc.accessors.length;
}
for(const accessor of idle.doc.accessors)accessor.bufferView+=parts.length;
doc.accessors.push(...idle.doc.accessors);
doc.bufferViews.push(...idle.doc.bufferViews);
parts.push(...idle.parts);
doc.animations=[animation];
// Compress one opaque material map at a time. No geometry or joint reduction.
sharp.concurrency(1);
sharp.cache(false);
for(const image of doc.images){
  const normal=image.name.includes('Normal'),diffuse=image.name.includes('Diffuse');
  const k=image.bufferView;
  const imageData=await sharp(parts[k],{sequentialRead:true}).removeAlpha()
    .resize({width:diffuse?2048:normal?1024:512,withoutEnlargement:true})
    .jpeg({quality:normal?94:89,chromaSubsampling:'4:4:4'}).toBuffer();
  image.mimeType='image/jpeg';
  image.name=image.name.replace(/\.png$/,'.jpg');
  parts[k]=imageData;
}
function pad(data,fill=0){return Buffer.concat([data,Buffer.alloc((4-data.length%4)%4,fill)])}
let size=0;
const chunks=parts.map((p,i)=>{
  Object.assign(doc.bufferViews[i],{byteOffset:size,byteLength:p.length});
  const data=pad(p);size+=data.length;return data;
});
doc.buffers=[{byteLength:size}];
const json=pad(Buffer.from(JSON.stringify(doc)),32);
const word=n=>{const b=Buffer.alloc(4);b.writeUInt32LE(n);return b};
const glb=Buffer.concat([Buffer.from('glTF'),word(2),word(28+json.length+size),
 word(json.length),Buffer.from('JSON'),json,word(size),Buffer.from('BIN\0'),...chunks]);
const {plantIdle,validateIdle}=await import('./idle-feet.mjs');
await plantIdle(glb);
await validateIdle(glb);
mkdirSync('assets/models',{recursive:true});
writeFileSync('assets/models/ninja-idle.glb',glb);
console.log('Ninja GLB',glb.length,'bytes,',animation.channels.length,'animation channels');
