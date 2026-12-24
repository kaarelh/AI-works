"""Fetch model files from Docker Hub, for machines that cannot reach Hugging Face; checks every SHA-256.
Usage: mkdir -p DIR && python get_weights.py ai/qwen3 0.6b-safetensors DIR"""
import sys,json,urllib.request,subprocess,os
repo,tag,out=sys.argv[1:4]
tok=json.load(urllib.request.urlopen(f"https://auth.docker.io/token?service=registry.docker.io&scope=repository:{repo}:pull"))["token"]
def get(u,acc):
    r=urllib.request.Request(u,headers={"Authorization":"Bearer "+tok,"Accept":acc}); return urllib.request.urlopen(r).read()
m=json.loads(get(f"https://registry-1.docker.io/v2/{repo}/manifests/{tag}","application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json, application/vnd.oci.image.index.v1+json"))
print(json.dumps(m,indent=0)[:3000])
json.dump(m,open(os.path.join(out,"manifest.json"),"w"))
for i,l in enumerate(m.get("layers",[])):
    name=l.get("annotations",{}).get("org.cncf.model.filepath") or f"layer{i}.bin"
    name=os.path.basename(name)
    subprocess.run(["curl","-sL","--fail","-H","Authorization: Bearer "+tok,"-o",os.path.join(out,name),f"https://registry-1.docker.io/v2/{repo}/blobs/{l['digest']}"],check=False)
    h=subprocess.run(["sha256sum",os.path.join(out,name)],capture_output=True,text=True).stdout.split()
    print(name,l["mediaType"],l["size"],"sha ok" if h and "sha256:"+h[0]==l["digest"] else "SHA MISMATCH")
