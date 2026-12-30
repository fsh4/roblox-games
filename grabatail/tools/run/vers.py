import urllib.request,json
import os; k=open(os.environ['RBX_KEY_FILE']).read().strip()
r=json.load(urllib.request.urlopen(urllib.request.Request('https://apis.roblox.com/assets/v1/assets/17581720949/versions?maxPageSize=6',headers={'x-api-key':k})))
for v in r['assetVersions']: print(v['path'].split('/')[-1],v['createTime'][:19],'published' if v.get('published') else 'saved')
