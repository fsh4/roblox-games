import urllib.request,json
import os,sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import cloud
k=cloud.api_key()
r=json.load(urllib.request.urlopen(urllib.request.Request('https://apis.roblox.com/assets/v1/assets/17581720949/versions?maxPageSize=6',headers={'x-api-key':k})))
for v in r['assetVersions']: print(v['path'].split('/')[-1],v['createTime'][:19],'published' if v.get('published') else 'saved')
