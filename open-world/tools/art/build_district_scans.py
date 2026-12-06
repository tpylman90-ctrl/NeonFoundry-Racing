"""Download CC0 sources, verify provider hashes, and repack mobile map data.
Usage: python tools/art/build_district_scans.py assets/city/district_materials /tmp/foundry-scan-source
Requires Pillow and NumPy. The checked-in PNGs are ready to import without network.
"""
from pathlib import Path
import sys
import subprocess
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
import hashlib,numpy as np,json,io
OUT=Path(sys.argv[1]).resolve()
ROOT=Path(sys.argv[2]).resolve()
ROOT.mkdir(parents=True,exist_ok=True)
OUT.mkdir(parents=True,exist_ok=True)
IDS={
    'foundry_brick':'factory_brick',
    'garden_stone':'white_sandstone_blocks_02',
    'exchange_tiles':'rectangular_facade_tiles',
    'quay_steel':'worn_corrugated_iron',
    'skyline_cast':'precast_concrete_wall',
    'garden_path':'herringbone_pavement_02',
    'plaza_tiles':'large_grey_tiles',
    'quay_paving':'cobblestone_embedded_asphalt',
    'road_repair':'road_damaged_clean',
}
def fetch(url):
    assert url.startswith(('https://api.polyhaven.com/','https://dl.polyhaven.org/'))
    return subprocess.check_output(["curl","-fsSL","--retry","1","--max-time","20","--max-filesize","12000000",url])
def bake(item):
    purpose,asset=item
    spec=json.loads(fetch(f'https://api.polyhaven.com/files/{asset}'))
    def read(map, alias):
        choices=spec[map]['1k']
        rec=choices.get('jpg') or choices.get('png')
        data=fetch(rec['url'])
        assert len(data)==rec['size'] and hashlib.md5(data).hexdigest()==rec['md5']
        (ROOT/f'{asset}_{alias}').write_bytes(data)
        with Image.open(io.BytesIO(data)) as i:
            return i.convert('RGB').resize((256,256),Image.Resampling.LANCZOS),{'url':rec['url'],'sha256':hashlib.sha256(data).hexdigest()}
    base,br=read('Diffuse','base')
    norm,nr=read('nor_gl','normal')
    rough,rr=read('Rough','rough')
    material={}
    for key,img in [('color',base),('normal',norm),('rough',rough)]: material[key]=list(np.array(img).mean(axis=(0,1)).round(1))
    # Recenter photographic luma; tint comes from each district. Keep normal XY linear.
    rgb=np.asarray(base).astype('float32') / 255
    linear=np.where(rgb<=.04045,rgb/12.92,((rgb+.055)/1.055)**2.4)
    y=linear@np.array([.2126,.7152,.0722])
    gain=.75
    luma=np.uint8(np.clip((.56+gain*(y/np.median(y)-1)*.50)*255,27,248))
    n=np.array(norm)
    ro=np.array(rough.convert('L'))
    path=OUT/f'{purpose}.png'
    Image.fromarray(np.stack([luma,n[:,:,0],n[:,:,1],ro],axis=-1),'RGBA').save(path,optimize=True)
    return purpose,{'asset':asset,'maps':{'base':br,'normal_gl':nr,'roughness':rr},'packed_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'source_channel_means':material}
with ThreadPoolExecutor(max_workers=6) as ex:
    provenance=dict(ex.map(bake,IDS.items()))
(OUT/'source-manifest.json').write_text(json.dumps({'license':'CC0-1.0','source':'https://polyhaven.com/','encoding':'RGBA: centered linear luminance, GL normal X, GL normal Y, linear roughness. 256 square, no sRGB decode.','materials':provenance},indent=2)+'\n')
print('Completed:',[(p.name,p.stat().st_size) for p in OUT.iterdir()])
