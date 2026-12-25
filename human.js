// Packed bind-space vertices from tools/pack.py. Decode once per body type.
const decodedBodies=[];
function decodeBody(T,type){
 if(decodedBodies[type])return decodedBodies[type];
 const raw=bodies[type],bytes=s=>Uint8Array.from(atob(s),c=>c.charCodeAt(0));
 const data=bytes(raw.v),view=new DataView(data.buffer),n=data.length/21;
 const pos=new Float32Array(n*3),normal=new Int8Array(n*3),joints=new Uint8Array(n*4),weights=new Uint8Array(n*4);
 for(let i=0,k=0;i<n;i++,k+=21){
   for(let j=0;j<3;j++)pos[3*i+j]=view.getInt16(k+2*j,true)/100;
   normal.set(data.subarray(k+6,k+9),i*3);
   joints.set(data.subarray(k+10,k+14),i*4);weights.set(data.subarray(k+14,k+18),i*4)
   for(let j=4*i;j<4*i+4;j++)if(joints[j]===11||joints[j]===35)joints[j]--
 }
 const geo=new T.BufferGeometry();
 geo.setAttribute('region',new T.BufferAttribute(Uint8Array.from({length:n},(_,i)=>data[21*i+9]),1));
 geo.setIndex(new T.BufferAttribute(new Uint16Array(bytes(raw.i).buffer),1));
 geo.setAttribute('position',new T.BufferAttribute(pos,3));
 geo.setAttribute('normal',new T.BufferAttribute(normal,3,true));
 geo.setAttribute('skinIndex',new T.BufferAttribute(joints,4));
 geo.setAttribute('skinWeight',new T.BufferAttribute(weights,4,true));
 return decodedBodies[type]={geo,data,bind:raw.bind.map(v=>new T.Vector3(...v))}
}

// Use the undeformed body coordinates as a continuous fabric pattern.
// Seams stay crisp at close range and follow the character through skinning.
function fighterMaterial(T,id,colors){
 const mat=new T.MeshStandardMaterial({vertexColors:true,roughness:.67,side:T.DoubleSide});
 mat.onBeforeCompile=shader=>{
   const uniforms={primary:colors.color,trim:colors.light,secondary:colors.dark,
     jacket:['#30394b','#e6eaf1','#363844','#105060','#fcefee'][id],
     pants:['#242839','#182439','#333644','#142433','#3e2a50'][id]};
   for(const [key,value] of Object.entries(uniforms))shader.uniforms[key]={value:new T.Color(value)};
   shader.uniforms.styleId={value:id};
   const vary='varying vec3 rest; varying float surface;\n';
   shader.vertexShader=vary+'attribute float region;\n'+shader.vertexShader.replace('#include <begin_vertex>',
     '#include <begin_vertex>\nrest=position;surface=region;');
   shader.fragmentShader=vary+'uniform vec3 primary, trim, secondary, jacket, pants; uniform float styleId;\n'+shader.fragmentShader.replace('#include <color_fragment>',`
     #include <color_fragment>
     if(surface<0.5||surface>5.5){
       float x=rest.x,y=rest.y,z=abs(rest.z);
       float weave=1.+.04*cos(y*3.+z)*sin(z*2.-x);
       vec3 ink=vec3(.007,.011,.023);
       vec3 cloth=diffuseColor.rgb;
       float belt=166.-z*.1;
       if(y<belt){
         float stripe=z+x*.16;
         cloth=pants;
         if(stripe>27.)cloth=secondary;
         if(abs(stripe-28.)<1.2)cloth=primary;
         if(abs(stripe-25.)<.45)cloth=trim;
         float cut=y+z*.26+4.*sin(x*.15);
         if(cut<91.)cloth=ink;
         if(abs(cut-92.)<1.)cloth=primary;
         if(cut>98.&&cut<111.)cloth*=.72+.17*cos(cut*2.6);
         if(y>belt-13.)cloth=ink;
         if(abs(y-belt+10.)<1.3)cloth=primary;
         if(y>belt-10.&&z<6.&&x>0.)cloth=trim;
         cloth*=1.+.055*sin(y*.75+x*.18);
       }else if(y<243.||z>16.||surface>5.5){
         float neck=length(vec2(z,x+4.));
         if(z>37.){
           if(styleId==1.||styleId==4.||styleId==3.)cloth=jacket;
           if(z<53.&&styleId!=2.)cloth=secondary;
           if(abs(z-51.)<1.5)cloth=primary;
           if(abs(z-48.)<.6)cloth=trim;
           if(z>76.)cloth=ink;
           if(z>82.)cloth=secondary;
           if(abs(z-84.)<1.)cloth=trim;
         }else if(styleId!=2.){
           cloth=jacket;
           float seam=x>0.?z-.29*(y-173.):y-.68*z-193.;
           if(x>0.&&seam<0.)cloth=ink;
           if(abs(seam)<3.5)cloth=secondary;
           if(abs(seam-3.)<1.)cloth=primary;
           if(abs(seam+2.5)<.45)cloth=trim;
           if(x<0.&&abs(seam-7.)<1.)cloth=primary;
           if(z>22.&&y<220.)cloth=secondary;
           if(abs(z-22.)<.75&&y<220.)cloth=primary;
           if(y>219.+z*.45)cloth=secondary;
           if(y>224.+z*.45)cloth=primary;
           if(y>233.&&neck<14.)cloth=diffuseColor.rgb;
           if(x<0.&&abs(z-5.)<1.7&&y>180.&&y<190.)cloth=trim;
           cloth*=1.+.08*cos(y*.78+sin(z*.44)+x*.11);
         }
       }
       diffuseColor.rgb=cloth*weave;
     }`);
 };
 return mat
}

function uniformColors(T,body,colors){
 const {geo,data}=body;
 const palette=[colors.skin,'#fff','#20161c','#813f34','#eee',colors.hair,colors.skin].map(c=>new T.Color(c));
 const n=geo.attributes.position.count,rgb=new Uint8Array(n*3);
 for(let i=0;i<n;i++){
   const col=palette[data[21*i+9]];
   for(let j=0;j<3;j++){
     const tint=data[21*i+18+j]/255;
     rgb[3*i+j]=Math.round(255*(j===0?col.r:j===1?col.g:col.b)*tint*tint)
   }
 }
 return new T.BufferAttribute(rgb,3,true)
}

function createHuman(T,root,id,colors){
 const type=+(id===1||id===4),body=decodeBody(T,type),{bind}=body;
 const geo=new T.BufferGeometry();
 for(const [name,a] of Object.entries(body.geo.attributes))geo.setAttribute(name,a);
 geo.setIndex(body.geo.index);
 geo.setAttribute('color',uniformColors(T,body,colors));
 // Vary the cut and silhouette while keeping the original face UV colors.
 if(id===0||id===3||id===4){
   const pos=geo.attributes.position.clone();
   for(let i=0;i<pos.count;i++){
     if(body.data[21*i+9]!==5)continue;
     const x=pos.getX(i),h=clamp((pos.getY(i)-280)/11,0,1);
     if(id===4){
       const tie=clamp((-x-14)/8,0,1);
       pos.setX(i,x-11*tie);pos.setY(i,pos.getY(i)-25*tie*tie)
     }else{
     pos.setY(i,pos.getY(i)+h*(id===0?3.5:7));
     pos.setX(i,x-h*(id===0?2:6))
     }
   }
   geo.setAttribute('position',pos)
 }
 const mat=fighterMaterial(T,id,colors);
 const mesh=new T.SkinnedMesh(geo,mat);
 const bones=bind.map(v=>{const b=new T.Bone();b.position.copy(v);mesh.add(b);return b});
 mesh.bind(new T.Skeleton(bones,bind.map(v=>new T.Matrix4().makeTranslation(-v.x,-v.y,-v.z))),new T.Matrix4());
 mesh.frustumCulled=false;root.add(mesh);
 const vec=(...a)=>new T.Vector3(...a),up=vec(0,1,0);
 const bulk=[1.09,1,1.29,1.18,.98][id];
 function orient(i,p,q,sx=1,sy=1,sz=1){
   const b=bones[i];
   b.position.copy(p);b.position.y-=40;b.quaternion.copy(q);b.scale.set(sx,sy,sz)
 }
 function basis(x,y,z){return new T.Quaternion().setFromRotationMatrix(new T.Matrix4().makeBasis(x,y,z))}
 function update({pelvis,chest,head,nod,hipYaw,front,axis,across,legs,arms}){
   const torso=basis(front,axis,across),hips=new T.Quaternion().setFromAxisAngle(up,hipYaw);
   const top=bind[8].y-bind[0].y;
   const center=pelvis.clone().addScaledVector(up,7);
   const length=chest.distanceTo(center)/top;
   const width=34/Math.abs(bind[8].z)*bulk*.92;
   for(let i=0;i<=3;i++){
     const h=(bind[i].y-bind[0].y)/top;
     const q=hips.clone().slerp(torso,Math.min(1,h*1.5));
     orient(i,center.clone().lerp(chest,h),q,bulk*(.9+.36*h),length,Math.min(width,1.17)*(.95+.22*h))
   }
   const skull=new T.Quaternion().setFromAxisAngle(vec(0,0,1),nod);
   const jaw=head.clone().add(vec(-3,-15,0));
   orient(4,chest.clone().lerp(jaw,.36),torso.clone().slerp(skull,.6),bulk,1,1);
   orient(5,jaw,skull,[1.18,1.14,1.26,1.16,1.1][id],1.15,1.15*bulk);
   for(const {f,sh,elbow,hand} of arms){
     const i=f===1?8:32;
     orient(i-1,sh.clone().lerp(chest,.82),torso,bulk,length,width);
     const direction=hand.clone().sub(elbow).normalize();
     const wrist=hand.clone().addScaledVector(direction,-8);
     const plane=elbow.clone().sub(sh).cross(direction).normalize().multiplyScalar(-f);
     for(const [j,a,b] of [[i,sh,elbow],[i+1,elbow,wrist]]){
       const z=b.clone().sub(a).normalize().multiplyScalar(-f);
       const x=plane.clone().cross(z).normalize(),y=z.clone().cross(x);
       const q=basis(x,y,z);
       orient(j,a,q,bulk*1.16,bulk*1.16,a.distanceTo(b)/bind[j].distanceTo(bind[j+1]));
       if(j===i+1)orient(j+1,wrist,q)
     }
   }
   for(const {f,hip,knee,foot,bootRotation} of legs){
     const i=f===1?55:60;
     const side=vec(0,0,1).applyQuaternion(hips);
     for(const [j,a,b] of [[i,hip,knee],[i+1,knee,foot]]){
       const y=a.clone().sub(b).normalize(),x=y.clone().cross(side).normalize(),z=x.clone().cross(y);
       orient(j,a,basis(x,y,z),bulk*1.06,a.distanceTo(b)/bind[j].distanceTo(bind[j+1]),bulk*1.06)
     }
     orient(i+2,foot,new T.Quaternion().setFromEuler(bootRotation))
   }
 }
 return {mesh,update,dispose(){root.remove(mesh);mesh.skeleton.dispose();geo.dispose();mat.dispose()}}
}
