"""Builds the uniform designer page: inlines data/uniforms/*.json into designer.html.
Usage: python3 tools/uniform_designer/build.py OUT.html [refs.json]"""
import json, sys, pathlib
root = pathlib.Path(__file__).resolve().parents[2]
d = root / "data" / "uniforms"
data = {k: json.loads((d / f"{k}.json").read_text(encoding="utf-8")) for k in ("fabrics", "dyes", "pieces", "presets")}
refs = json.loads(pathlib.Path(sys.argv[2]).read_text(encoding="utf-8")) if len(sys.argv) > 2 else []
data["refs"] = refs
page = (pathlib.Path(__file__).parent / "designer.html").read_text(encoding="utf-8")
blob = json.dumps(data, separators=(",", ":")).replace("</", "<\\/")
pathlib.Path(sys.argv[1]).write_text(page.replace("/*DATA*/null", blob), encoding="utf-8")
print("wrote", sys.argv[1], len(page) + len(blob), "bytes")
