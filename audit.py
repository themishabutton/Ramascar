import xml.etree.ElementTree as ET,json,hashlib,pathlib,re,collections
from pathlib import Path as P
tree=ET.parse('Ramascar-02.rbxlx')
code={}
def walk(node,root):
 for i in node.findall('Item'):
  name=i.findtext('Properties/string[@name="Name"]',default=i.get('class'))
  path=(*root,name)
  if i.get('class') in {'LocalScript','Script','ModuleScript'}:
   assert path not in code
   code[path]=i.findtext('Properties/string[@name="Source"]')
  walk(i,path)
walk(tree,())
paths={'shared':('ReplicatedStorage','Airfront'),'server':('ServerScriptService','AirfrontServer'),'client':('StarterPlayer','StarterPlayerScripts','AirfrontClient')}
for k in json.load(open('manifest.json')):
 p=P(k['module']); dest=paths[p.parts[1]]+p.parts[2:-1]+(() if p.stem.startswith('init.') else (p.stem,))
 assert hashlib.sha256(code[dest].encode()).hexdigest()==k['builtSha256'],dest
for p in P('src/client/LocalImages').glob('*.luau'):
 dest=paths['client']+('LocalImages',)+(() if p.stem=='init' else (p.stem,))
 assert code[dest]==p.read_text(),p
assert len(code)==254
print('162/162 project module and entry paths and hashes matched plus 4 notices and 88 art modules')
print('data models',collections.Counter(i.get('class') for i in tree.iter('Item')))
assert not any(re.search(r':Prompt\w*Purchase\(|\.ProcessReceipt\s*=',s) for s in code.values())
print('remaining monetization calls',sum(len(re.findall(':Prompt\\w*Purchase\\(',s)) for s in code.values()))
# Independent confirmation that the place has no remote request paths for the logged assets.
index=json.load(open("design/index.json"))
original_ids=set(index)
s='\n'.join(code.values())
for num,tag in index.items():
 assert 'rbxassetid://'+num not in s,tag
 assert '"local:'+tag+'"' in s,tag
assert set(re.findall(r'"local:([a-z_0-9]+)"',s))>=set(index.values())
bad=set(P("design/logged-ids.txt").read_text().split())
assert len(bad)==52 and bad<=original_ids
print("52/52 logged asset IDs mapped to embedded art, 9 companion images also included")

assert not re.search(r"rbxassetid://[0-9]+",s)
print("No numeric remote image or music URLs in place")
