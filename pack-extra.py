from pathlib import Path
import base64
for p in Path('.art').iterdir():
 n,w,h=p.name.split('.')
 data=base64.b64encode(p.read_bytes()).decode()
 Path('src/client/LocalImages',n+'.luau').write_text('return {w='+w+',h='+h+',data="'+data+'"}\n')
