import subprocess, re, sys
def segments(path, noise="-35dB", gap=0.15):
    r = subprocess.run(["ffmpeg","-hide_banner","-nostats","-i",path,"-af",f"silencedetect=n={noise}:d={gap}","-f","null","-"],capture_output=True,text=True).stderr
    dur = float(subprocess.run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",path],capture_output=True,text=True).stdout or 0)
    starts=[float(x) for x in re.findall(r"silence_start: ([\d.]+)",r)]; ends=[float(x) for x in re.findall(r"silence_end: ([\d.]+)",r)]
    # sound segments are between silence_end and next silence_start
    segs=[]; t=0.0
    marks=sorted([(s,'s') for s in starts]+[(e,'e') for e in ends])
    cur = 0.0 if (not marks or marks[0][1]=='s') else None
    for v,k in marks:
        if k=='s' and cur is not None: segs.append((cur,v)); cur=None
        elif k=='e': cur=v
    if cur is not None: segs.append((cur,dur))
    return [(round(a,3),round(b,3)) for a,b in segs if b-a>0.03], dur
def peak(path,a,b):
    r = subprocess.run(["ffmpeg","-hide_banner","-nostats","-ss",str(a),"-t",str(max(0.05,b-a)),"-i",path,"-af","volumedetect","-f","null","-"],capture_output=True,text=True).stderr
    m=re.search(r"max_volume: ([-\d.]+) dB",r); return float(m.group(1)) if m else None
if __name__=="__main__":
    for p in sys.argv[1:]:
        segs,dur=segments(p)
        print(p.split('/')[-1], f"{dur:.2f}s", " ".join(f"[{a}-{b} {peak(p,a,b)}]" for a,b in segs[:8]))
