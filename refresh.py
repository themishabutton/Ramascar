from pathlib import Path
import json,hashlib
p=Path('manifest.json')
m=json.loads(p.read_text())
for x in m:
 x['builtSha256']=hashlib.sha256(Path(x['module']).read_bytes()).hexdigest()
p.write_text(json.dumps(m,indent=2))
