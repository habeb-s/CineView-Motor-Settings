#!/usr/bin/env python3
"""Build fixed-dish editions from the public Motor release. Run from repository root."""
from collections import Counter
from pathlib import Path
import hashlib
import json
import re
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BASE = "https://raw.githubusercontent.com/habeb-s/CineView-Motor-Settings/main"
CLUSTERS = {"26e": {255,260}, "7w": {3520,3530}, "13e": {130}, "16e": {160,161,162}}
EDITIONS = {"duo": ("26e","7w"), "trio": ("26e","7w","13e"), "quad": ("26e","7w","13e","16e")}
CREDITS = "userbouquet.cineview_credits.tv"
RADIO = "userbouquet.favourites.radio"
def digest(data): return hashlib.sha256(data).hexdigest()
def chunks(b):
    r=[]
    for line in b.decode().splitlines(keepends=True):
        if line.startswith("#SERVICE ") or not r:r.append(line)
        else:r[-1]+=line
    return r
def key(r):
    if not r.startswith("#SERVICE 1:0:"):return None
    t=r.splitlines()[0].split(":")
    return tuple(int(t[i],16) for i in (3,6,4,5))
def rec_key(r):return tuple(int(x,16) for x in r[0].split(b":")[:4])
def ref(n,radio=False):return f'#SERVICE 1:7:{2 if radio else 1}:0:0:0:0:0:0:0:FROM BOUQUET "{n}" ORDER BY bouquet\n'
def zip_write(path,files):
    with zipfile.ZipFile(path,"w",zipfile.ZIP_DEFLATED,compresslevel=9) as z:
        for n,b in sorted(files.items()):
            i=zipfile.ZipInfo(n,(2026,1,1,0,0,0));i.compress_type=zipfile.ZIP_DEFLATED;i.external_attr=0o100644<<16
            z.writestr(i,b,compresslevel=9)
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None and {n:z.read(n) for n in z.namelist()}==files
def main():
    src=ROOT/"releases/CineView-Motor-Settings.zip"
    mf=json.loads((ROOT/"version.json").read_text())
    assert mf["edition"]=="public" and digest(src.read_bytes())==mf["sha256"]
    with zipfile.ZipFile(src) as z:
        assert z.testzip() is None
        source={n:z.read(n) for n in z.namelist()}
    assert not any("adult" in n.lower() for n in source)
    raw=source["lamedb"]
    head,rest=raw.split(b"\ntransponders\n",1);tp,rest=rest.split(b"\nend\nservices\n",1);ss,tail=rest.split(b"\nend",1)
    lines=tp.splitlines();assert len(lines)%3==0
    trans=[lines[i:i+3] for i in range(0,len(lines),3)]
    lines=ss.splitlines();assert len(lines)%3==0
    services=[lines[i:i+3] for i in range(0,len(lines),3)]
    idx=re.findall(r'FROM BOUQUET "([^"]+)"',source["bouquets.tv"].decode())
    installer=(ROOT/"installer.sh").read_text()
    restore=(ROOT/"restore.sh").read_bytes()
    assert digest(restore)==mf["restore_sha256"]
    assert installer.count("BASE="+BASE)==1
    for edition,clusters in EDITIONS.items():
        allowed=set.union(*(CLUSTERS[c] for c in clusters))
        t=[r for r in trans if int(r[0].split(b":")[0],16)>>16 in allowed]
        tpkeys={tuple(int(x,16) for x in r[0].split(b":")) for r in t}
        s=[r for r in services if rec_key(r)[1]>>16 in allowed and rec_key(r)[1:] in tpkeys]
        skeys={rec_key(r) for r in s}
        files={"satellites.xml":source["satellites.xml"],"lamedb":head+b"\ntransponders\n"+b"\n".join(b"\n".join(r) for r in t)+b"\nend\nservices\n"+b"\n".join(b"\n".join(r) for r in s)+b"\nend"+tail}
        selected=[]
        for cluster in clusters:
            names=[n for n in idx if n==f"userbouquet.{cluster}.tv" or n.startswith(f"userbouquet.{cluster}_")]
            assert len(names)==7,(cluster,names)
            selected.extend(names)
            allrefs=[]
            for n in names:
                files[n]=source[n]  # byte-identical to Motor organization
                kk=[key(r) for r in chunks(files[n]) if key(r)]
                assert set(kk)<=skeys and all(k[1]>>16 in CLUSTERS[cluster] for k in kk)
                allrefs.extend(kk)
            assert len(allrefs)==len(set(allrefs)),cluster
        files[CREDITS]=source[CREDITS].replace(b"Motor V2",edition.title().encode())
        files["bouquets.tv"]=("#NAME User - bouquets (TV)\n"+ref(CREDITS)+"".join(ref(n) for n in selected)).encode()
        rr=chunks(source[RADIO]);seen=set();radio=[]
        for r in rr[1:]:
            k=key(r)
            if k and k in skeys and k not in seen:radio.append(r);seen.add(k)
        files[RADIO]=(rr[0]+"".join(radio)).encode()
        files["bouquets.radio"]=("#NAME User - bouquets (Radio)\n"+ref(RADIO,True)).encode()
        assert all(n in ("lamedb","satellites.xml","bouquets.tv","bouquets.radio") or re.fullmatch(r"userbouquet\.[a-zA-Z0-9_.-]+\.(tv|radio)",n) for n in files)
        assert all(b"://" not in b for n,b in files.items() if n.endswith((".tv",".radio")))
        path=ROOT/"editions"/edition;path.mkdir(parents=True,exist_ok=True)
        pkg=path/"releases"/f"CineView-{edition.title()}-Settings.zip";pkg.parent.mkdir(exist_ok=True)
        zip_write(pkg,files)
        # Existing installer name/logic stays unchanged; each edition has its own manifest and package.
        script=installer.replace("BASE="+BASE,"BASE="+BASE+"/editions/"+edition,1).replace("releases/CineView-Motor-Settings.zip",f"releases/CineView-{edition.title()}-Settings.zip")
        script=script.replace("CINEVIEW MOTOR SETTINGS | SMART INSTALLER",f"CINEVIEW {edition.upper()} SETTINGS | SMART INSTALLER")
        (path/"installer.sh").write_text(script);(path/"restore.sh").write_bytes(restore)
        manifest={"version":mf["version"],"edition":edition,"sha256":digest(pkg.read_bytes()),"bytes":pkg.stat().st_size,"tv_bouquets":len(selected)+1,"services":len(s),"restore_sha256":digest(restore),"satellite_bouquets":len(selected)}
        (path/"version.json").write_text(json.dumps(manifest,indent=2)+"\n")
        print(edition, "PASS",len(selected),"satellite bouquets",len(s),"services",len(radio),"radio references",len(tpkeys),"transponders",manifest["sha256"])
if __name__=="__main__": main()
