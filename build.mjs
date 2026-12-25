import { copyFileSync, mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';

mkdirSync('dist', { recursive: true });
for(const dir of ['vendor','models'])mkdirSync('dist/assets/'+dir,{recursive:true});
// Ship only one set of models. The standalone page also works on file://.
const local=existsSync('assets/models/match.js');
const omit=new Set(local?['bodies.js','capture.js','human.js']:['assets/models/match.js']);
const scripts=[];
const index=readFileSync('index.html','utf8').replace(/<script src="([^"]+)"><\/script>/g,(tag,file)=>{
  if(omit.has(file))return '';
  scripts.push(file);
  return tag;
});
writeFileSync('dist/index.html',index);
for (const file of ['favicon.svg', ...scripts, 'three.LICENSE.txt', 'CREDITS.txt']) {
  copyFileSync(file, 'dist/' + file);
}

// A self-contained edition for offline play, including the Three.js license.
let portable = index
  .replace('href="favicon.svg"', 'href="data:image/svg+xml;base64,' + readFileSync('favicon.svg').toString('base64') + '"')
  .replace('<!doctype html>', () => '<!doctype html>\n<!--\n' + readFileSync('CREDITS.txt','utf8') + '\n' + readFileSync('three.LICENSE.txt', 'utf8') + '\n-->');
for (const file of scripts) {
  const code = readFileSync('dist/'+file, 'utf8').replace(/<\/script/gi, '<\\/script');
  portable = portable.replace('<script src="' + file + '"></script>', () => '<script>\n' + code + '\n</script>');
}
writeFileSync('dist/IronFist8.html', portable);
