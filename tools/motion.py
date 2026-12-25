"""Convert CMU BVH joint rotations into fighter-local effector tracks."""
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
import json

def read(name):
    lines=Path('builds/sources/'+name+'.bvh').read_text().splitlines()
    data=np.loadtxt(lines[lines.index('MOTION')+3:])[1:]
    positions,rotations,stack={}, {}, []
    column=3
    for line in lines:
        tokens=line.split()
        if not tokens: continue
        tag=tokens[0]
        if tag=='MOTION': break
        if tag in ('ROOT','JOINT','End'): current=tokens[1]
        if tag=='{': stack.append(current)
        if tag=='}': stack.pop()
        if tag=='OFFSET': offset=np.array(tokens[1:],float)
        if tag=='CHANNELS':
            assert [s[0] for s in tokens[-3:]]==list('ZYX')
            rot=Rotation.from_euler('ZYX',data[:,column:column+3],degrees=True)
            column+=3
            if len(stack)==1:
                positions[current]=data[:,:3]
            else:
                parent=stack[-2]
                positions[current]=positions[parent]+rotations[parent].apply(offset)
                rot=rotations[parent]*rot
            rotations[current]=rot
    return positions

def clip(p,start,hit,end,forward):
    # Face +X with the lead arm at -Z. Resample startup and recovery
    # separately so a collision always corresponds to the captured extension.
    idx=np.rint(np.r_[np.linspace(start,hit,17),np.linspace(hit,end,17)[1:]]).astype(int)
    x,z=np.array(forward)/np.linalg.norm(forward)
    def local(v):
        return v[idx]@np.array([[x,0,-z],[0,1,0],[z,0,x]])*8.8
    chest=(p['LeftArm']+p['RightArm'])/2
    tracks=[local(chest-p['Hips']),local(p['LeftArm']-chest)]
    for side in ['Left','Right']:
        tracks.extend([local(p[side+'Hand']-chest),local(p[side+'ForeArm']-chest),
            local(p[side+'Foot']-p['Hips']),local(p[side+'Leg']-p['Hips'])])
    return np.stack(tracks,axis=1).round(1).tolist()

box=read('14_01')
kick=read('135_04')
clips=dict(jab=clip(box,249,288,322,[-.71,.7]),cross=clip(box,301,336,380,[-.71,.7]),
    guard=clip(box,374,447,520,[-.71,.7]),kick=clip(kick,504,583,663,[0,1]))
Path('capture.js').write_text('// CMU Graphics Lab 14_01 and 135_04. See CREDITS.txt.\nconst captures='+json.dumps(clips,separators=(',',':'))+';\n')
