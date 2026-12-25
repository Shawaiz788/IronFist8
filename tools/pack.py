"""Pack two CC BY 4.0 Vinish athletic base bodies. Run from repo root with NumPy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image
from io import BytesIO
import base64,json,struct

def model(name):
    data=Path('builds/sources/'+name+'.glb').read_bytes()
    end=20+struct.unpack('<I',data[12:16])[0]
    g=json.loads(data[20:end])
    def view(i):
        v=g['bufferViews'][i]
        start=end+8+v.get('byteOffset',0)
        return data[start:start+v['byteLength']]
    def read(i):
        a=g['accessors'][i]
        v=g['bufferViews'][a['bufferView']]
        dtype=np.dtype({5121:'u1',5123:'<u2',5126:'<f4'}[a['componentType']])
        n=int(a['type'][-1]) if a['type']!='SCALAR' else 1
        return np.ndarray((a['count'],n),dtype,view(a['bufferView']),a.get('byteOffset',0),(v.get('byteStride',dtype.itemsize*n),dtype.itemsize))
    joints=np.zeros((65,3))
    for i,node in enumerate(g['nodes'][:65]):
        joints[i]+=node['translation']
        for j in node.get('children',[]): joints[j]=joints[i]
    streams,faces=[],[]
    total=0
    scale=260/joints[5,1]
    for prim in g['meshes'][0]['primitives']:
        a={k:read(v) for k,v in prim['attributes'].items()}
        mat=prim['material']
        pos=a['POSITION']
        # Gloves and boots cover extremities. Omit hidden fingers, toes and dental interiors.
        if mat in (3,4): continue
        ix=read(prim['indices']).reshape(-1,3)
        keep=(np.abs(pos[:,0])<joints[10,0]+.012)&(pos[:,1]>.095)
        ix=ix[keep[ix].all(1)]
        # Weld near-duplicates and reduce density outside faces.
        precision=np.where(pos[:,1]>joints[5,1]-.04,.0022,.008)
        key=np.round(pos/precision[:,None]).astype(int)
        if mat in (1,2): key=np.arange(len(pos))[:,None]
        _,first,mapping=np.unique(key,axis=0,return_index=True,return_inverse=True)
        tris=mapping.reshape(-1)[ix]
        tris=tris[(tris!=np.roll(tris,1,axis=1)).all(1)]
        used,tris=np.unique(tris.flatten(),return_inverse=True)
        idx=first[used]
        faces.append(tris+total)
        total+=len(idx)
        tint=a.get('COLOR_0',np.full((len(pos),4),255))[idx,:3]/255
        if 'TEXCOORD_0' in a:
            texture=g['materials'][mat]['pbrMetallicRoughness']['baseColorTexture']['index']
            image=g['images'][g['textures'][texture]['source']]
            tex=np.asarray(Image.open(BytesIO(view(image['bufferView']))))
            u,v=np.floor((a['TEXCOORD_0'][idx]%1)*tex.shape[0]).astype(int).T%tex.shape[0]
            tint*=tex[v,u,:3]/255
        def convert(p): return p[:,[2,1,0]]*[1,1,-1]
        w=a['WEIGHTS_0'][idx]
        w=np.rint(w/w.sum(1)[:,None]*255)
        streams.append(np.column_stack([
            np.round(convert(pos[idx])*scale*100).astype('<i2',order='C').view('u1'),
            np.round(convert(a['NORMAL'][idx])*127).astype('i1').view('u1'),
            np.full(len(idx),mat),a['JOINTS_0'][idx],w,tint*255
        ]).astype('u1'))
    assert total<65536
    enc=lambda a:base64.b64encode(a.tobytes()).decode()
    print(name,total,'vertices',sum(len(f) for f in faces)//3,'triangles')
    return dict(bind=(convert(joints)*scale).round(3).tolist(),v=enc(np.vstack(streams)),i=enc(np.concatenate(faces).astype('<u2')))

if __name__=='__main__':
    bodies=[model(n) for n in ('man','woman')]
    Path('bodies.js').write_text('// Athletic Man and Athletic Woman by vinish.dev, adapted under CC BY 4.0. See CREDITS.txt.\nconst bodies='+json.dumps(bodies,separators=(',',':'))+';\n')
