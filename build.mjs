import { copyFileSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';

mkdirSync('dist', { recursive: true });
const scripts = ['three.min.js', 'effects.js', 'rig.js', 'arena.js'];
for (const file of ['index.html', 'favicon.svg', ...scripts, 'three.LICENSE.txt']) {
  copyFileSync(file, 'dist/' + file);
}

// A self-contained edition for offline play, including the Three.js license.
let portable = readFileSync('index.html', 'utf8')
  .replace('href="favicon.svg"', 'href="data:image/svg+xml;base64,' + readFileSync('favicon.svg').toString('base64') + '"')
  .replace('<!doctype html>', () => '<!doctype html>\n<!--\n' + readFileSync('three.LICENSE.txt', 'utf8') + '\n-->');
for (const file of scripts) {
  const code = readFileSync(file, 'utf8').replace(/<\/script/gi, '<\\/script');
  portable = portable.replace('<script src="' + file + '"></script>', () => '<script>\n' + code + '\n</script>');
}
writeFileSync('dist/IronFist8.html', portable);
