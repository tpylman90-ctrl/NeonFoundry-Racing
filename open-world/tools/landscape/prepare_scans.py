"""Prepare albedo scans and packed cliff relief from the named free sources."""
from pathlib import Path
from PIL import Image, ImageEnhance
from zipfile import ZipFile
import io
import sys
src=Path(sys.argv[1])
dest=Path(__file__).resolve().parents[2]/'assets/city/landscape'
for key,name in [('Ground053','woodland'),('Ground054','salt_sand'),('Ground079S','scree')]:
    with ZipFile(src/(key+'.zip')) as pack:
        k=next(n for n in pack.namelist() if n.endswith('_Color.jpg'))
        im=Image.open(io.BytesIO(pack.read(k))).convert('RGB')
        im=ImageEnhance.Color(im).enhance(.69 if name=='salt_sand' else .81)
        im.resize((512,512),Image.Resampling.LANCZOS).save(dest/(name+'.jpg'),quality=91,optimize=True)
for key,name in [('cliff_side_Diffuse','sediment'),('cliff_side_nor_gl','sediment_relief'),('pine_bark_Diffuse','bark')]:
    im=Image.open(src/(key+'.jpg')).convert('RGB')
    im.resize((512,512),Image.Resampling.LANCZOS).save(dest/(name+'.jpg'),quality=92,optimize=True)
