import re,sys,json,urllib.request,urllib.error,os
import os,sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import cloud
k=cloud.api_key()
B='https://apis.roblox.com/game-passes/v1/universes/6019046692/game-passes'
def call(u,m='GET',d=None,h={}):
    try:
        r=urllib.request.urlopen(urllib.request.Request(u,data=d,method=m,headers={'x-api-key':k,**h}),timeout=40); return r.status,r.read().decode()
    except urllib.error.HTTPError as e: return e.code,e.read().decode()[:300]
live={str(g['gamePassId']):(g.get('priceInformation') or {}).get('defaultPriceInRobux') for g in json.loads(call(B+'/creator?pageSize=50')[1])['gamePasses']}
text=open('src/shared/Products.luau').read(); text=text[:text.index('Items = (')]
for i,n,p in re.findall(r'Id = (\d+), Name = "([^"]+)", Price = (\d+)',text):
    print(n,'live',live.get(i),'code',p,end=' ')
    if len(sys.argv)>1 and sys.argv[1]=='set' and str(live.get(i))!=p:
        b=('--zz\r\nContent-Disposition: form-data; name="price"\r\n\r\n%s\r\n--zz--\r\n'%p).encode()
        print(*call(f'{B}/{i}','PATCH',b,{'Content-Type':'multipart/form-data; boundary=zz'}),end='')
    print()
