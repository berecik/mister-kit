#!/usr/bin/env python3
# make_db.py: makes db.json for the MiSTer Downloader from the newest file in releases/ and the get_*.sh scripts.
# Run by tools/release.sh. The ID (GITHUB in core.mk) must never change once people use it.
# Shared by all cores (change it in mister-kit and run mister-sync).
import glob, hashlib, json, os, re, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
conf = dict(re.findall(r"^(\w+) *= *(.*?) *$", open(ROOT + "/core.mk").read(), re.M))
NAME, ID, MENU = conf["NAME"], conf["GITHUB"], conf.get("MENU_DIR") or "_Computer"
URL = f"https://raw.githubusercontent.com/{ID}/main/"


def entry(path, **extra):
    data = open(os.path.join(ROOT, path), "rb").read()
    return {"hash": hashlib.md5(data).hexdigest(), "size": len(data), "url": URL + path, **extra}


core = os.path.basename(sorted(glob.glob(f"{ROOT}/releases/{NAME}_*.rbf"))[-1])
files = {f"{MENU}/{core}": entry("releases/" + core, tangle=[NAME.lower() + "_core"])}
folders = {MENU: {}, "games": {}, "games/" + NAME: {}}
# scripts for the Scripts menu of the MiSTer (ROM downloaders and the like) live in the project folder as get_*.sh
for s in sorted(glob.glob(ROOT + "/get_*.sh")):
    files["Scripts/" + os.path.basename(s)] = entry(os.path.basename(s))
    folders["Scripts"] = {}
db = {"v": 1, "db_id": ID, "timestamp": int(time.time()), "files": files, "folders": folders}
with open(ROOT + "/db.json", "w") as f:
    f.write(json.dumps(db, indent=1) + "\n")
print("db.json:", core)
