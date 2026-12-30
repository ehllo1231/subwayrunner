"""Save locally authored source without import caches, raw footage or personal data."""
from pathlib import Path
import zipfile, sys
out=Path("qa")/sys.argv[1]/"source.zip"
out.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(out,"w",zipfile.ZIP_DEFLATED) as z:
    for base in [".","tools","station","city","runner","sfx","train","psd"]:
        for f in sorted(Path(base).glob("*")):
            if f.suffix in {".gd",".gdshader",".py",".ps1",".godot",".tscn",".cfg",".json",".uid",".glb",".import",".wav",".png"}:
                z.write(f)

