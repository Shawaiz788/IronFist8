import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
let html=readFileSync('ninja-idle.html','utf8');
html=html.replace(/<script src="([^"]+)"><\/script>/g,(_,path)=>'<script>\n'+readFileSync(path,'utf8').replace(/<\/script/gi,'<\\/script')+'\n</script>');
const model='assets/models/ninja-idle.glb';
html=html.replace("const source='"+model+"';",()=>`const source=Uint8Array.from(atob('${readFileSync(model).toString('base64')}'),ch=>ch.charCodeAt(0)).buffer;`);
html=html.replace('<!doctype html>',()=>'<!doctype html>\n<!-- Local review. Ninja and Fighting Idle supplied from Mixamo.\n'+readFileSync('three.LICENSE.txt','utf8')+'\n-->');
mkdirSync('builds',{recursive:true});
writeFileSync('builds/Ninja-Idle.html',html);
