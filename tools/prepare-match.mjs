// One-time asset preparation on Windows, outside the game's browser build.
// npm install --prefix builds/loader --no-audit --no-fund fbx2gltf@0.9.7-p1 sharp@0.33.5
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import sharp from '../builds/loader/node_modules/sharp/lib/index.js';
import assert from 'node:assert/strict';
const tmp='builds/loader';
mkdirSync('assets/models',{recursive:true});
if(!process.argv.includes('--reuse')){
  for(const [src,name] of [['Ch24_nonPBR','ninja'],['Fighting Idle','guard'],['Exo Gray','Exo Gray'],['Boxing','Boxing'],['Illegal Knee','Illegal Knee']]){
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
import T from '../three.min.js';
import {plantIdle} from './idle-feet.mjs';
function bind(doc){
 const q=[],parent=[];
 doc.nodes.forEach((n,i)=>{
   q[i]=new T.Quaternion().fromArray(n.rotation);
   if(parent[i]!=null)q[i].premultiply(q[parent[i]]);
   for(const child of n.children||[])parent[child]=i;
 });
 return {q,parent}
}
const source=load('ninja').doc,srcBind=bind(source);
const encoded=[];
for(const model of ['ninja','Exo Gray']){
 const {doc,parts}=load(model);
 const dest=bind(doc),names=doc.nodes.map(n=>n.name);
 doc.animations=[];
 for(const key of ['guard','Boxing','Illegal Knee']){
   const idle=load(key),animation=idle.doc.animations[0];
   animation.name=key==='guard'?'Fighting Idle':key;
   for(const {target,sampler} of animation.channels){
     const name=idle.doc.nodes[target.node].name;
     const i=names.indexOf(name),j=source.nodes.findIndex(n=>n.name===name);
     assert.ok(i>=0&&j>=0,name);target.node=i;
     if(model==='ninja')continue;
     const a=idle.doc.accessors[animation.samplers[sampler].output];
     const buf=idle.parts[a.bufferView],off=buf.byteOffset+(a.byteOffset||0);
     if(target.path==='translation'){
       const values=new Float32Array(buf.buffer,off,a.count*3);
       for(let k=1;k<values.length;k+=3)values[k]+=.024;
       delete a.min;delete a.max;
     }else if(target.path==='rotation'){
       // Convert a local rotation by the change of rest axes on each side.
       const pre=dest.q[dest.parent[i]].clone().invert().multiply(srcBind.q[srcBind.parent[j]]);
       const post=srcBind.q[j].clone().invert().multiply(dest.q[i]);
       const values=new Float32Array(buf.buffer,off,a.count*4);
       for(let k=0;k<values.length;k+=4)
         new T.Quaternion().fromArray(values,k).premultiply(pre).multiply(post).normalize().toArray(values,k);
       delete a.min;delete a.max;
     }
   }
for(const sampler of animation.samplers){
  sampler.input+=doc.accessors.length;
  sampler.output+=doc.accessors.length;
}
for(const accessor of idle.doc.accessors)accessor.bufferView+=parts.length;
doc.accessors.push(...idle.doc.accessors);
doc.bufferViews.push(...idle.doc.bufferViews);
parts.push(...idle.parts);

   doc.animations.push(animation);
 }
// Compress one opaque material map at a time. No geometry or joint reduction.
sharp.concurrency(1);
sharp.cache(false);
const converted=new Set();
for(const image of doc.images){
  if(converted.has(image.bufferView)){image.mimeType='image/jpeg';continue}
  converted.add(image.bufferView);
  const normal=/normal/i.test(image.name),diffuse=/diffuse/i.test(image.name);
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

await plantIdle(glb);
writeFileSync('assets/models/'+(model==='ninja'?'ninja':'exo-gray')+'.glb',glb);
encoded.push(glb.toString('base64'));
console.log(model,glb.length,'bytes');
}
writeFileSync('assets/models/match.js','const fighterFiles='+JSON.stringify(encoded)+';\n');
