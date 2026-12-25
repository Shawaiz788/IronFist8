import {readFileSync,existsSync} from 'node:fs';
import {validateIdle} from './idle-feet.mjs';
const names=existsSync('assets/models/match.js')?['ninja','exo-gray']:['ninja-idle'];
for(const name of names)await validateIdle(readFileSync('assets/models/'+name+'.glb'));
