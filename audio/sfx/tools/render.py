import subprocess, re, json, sys, os
SRC, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
# layer: (source id, start s, length s, semitones (tape-style: lower = slower), gain dB, extra ffmpeg filter)
R = {
 "martini_henry_fire":      {"len": 1.0, "layers": [("662875", 0.0, 1.05, 0, 0, "")], "note": "Black-powder musket shot, real recording; stands in for the .577/450 Martini-Henry"},
 "remington_rolling_block_fire": {"len": 1.8, "layers": [("234869", 0.69, 1.8, 1, 0, "")], "note": "Black-powder musket shot pitched up a semitone to read slightly lighter than the Martini"},
 "muzzle_loader_fire":      {"len": 1.4, "layers": [("593908", 0.0, 1.4, -1, 0, "")], "note": "Black-powder musket shot, a little lower"},
 "mob_volley_distant":      {"len": 8.0, "layers": [("675624", 0.0, 8.0, 0, 0, "lowpass=f=5000")], "note": "Several muskets firing in battle, softened for distance: rifle-mob volleys"},
 "lee_enfield_fire":        {"len": 1.6, "layers": [("ffsl_1917_b_16p", 0.59, 1.6, 0, 0, "")], "note": "Real M1917 Enfield rifle (Free Firearm Sound Library), a close cousin of the Lee-Enfield"},
 "lee_enfield_bolt":        {"len": 2.1, "layers": [("802673", 0.0, 2.1, 0, 0, "")], "note": "Mauser 98k bolt cycle standing in for the Lee-Enfield bolt"},
 "express_mk1_fire":        {"len": 1.9, "layers": [("ffsl_mosin_nagant_m_26p", 1.12, 1.6, -2, 0, ""), ("ffsl_mosin_nagant_m_26p", 1.12, 1.2, -8, -7, "lowpass=f=300")], "note": "Real Mosin-Nagant (Free Firearm Sound Library) pitched down 2 semitones with a deeper copy for body: a heavier .45 Express"},
 "express_mk3_fire":        {"len": 2.8, "layers": [("737570", 0.0, 2.8, 0, 0, "")], "note": "Suppressed .50 BMG precision rifle (real recording): suppressed muzzle, supersonic crack remains"},
 "express_lmg_burst":       {"len": 1.6, "layers": [("482122", 0.0, 1.6, -1, 0, "")], "note": "Machine-gun burst from public-domain US military footage, a semitone lower"},
 "spats_25a_fire":          {"len": 2.0, "layers": [("ffsl_model_12_k_17p", 0.89, 1.5, -4, 0, ""), ("ffsl_model_12_k_17p", 0.89, 1.0, -9, -6, "lowpass=f=250")], "note": "Real 1912 Winchester Model 12 pump shotgun (Free Firearm Sound Library) pitched down 4 semitones with a deeper copy for body: a 25 mm shotgun"},
 "dsl14_fire":              {"len": 0.7, "layers": [("466310", 0.0, 0.6, -3, 0, "")], "note": "Real air rifle shot, slowed and lowered (as the uploader suggests) for a big-bore pneumatic"},
 "dsl_cx_fire":             {"len": 0.5, "layers": [("384919", 0.0, 0.45, -2, 0, "")], "note": "Recorded crossbow release, two semitones lower for a heavy-draw bow (impact cut off)"},
 "enfield_revolver_fire":   {"len": 1.0, "layers": [("346906", 0.39, 1.0, 0, 0, "")], "note": ".38 revolver shot standing in for the Enfield revolver"},
 "gardner_gun_burst":       {"len": 3.0, "layers": [("239596", 0.0, 3.0, 0, 0, "")], "note": "Gatling gun recorded close (field recording) for a crank-operated gun such as the Gardner"},
 "bullet_flyby_ricochet":   {"len": 0.6, "layers": [("886465", 0.0, 0.6, 0, 0, "")], "note": "Bullet fly-by with ricochet"},
}
def run(args): return subprocess.run(args, capture_output=True, text=True)
for name, r in R.items():
    ins, chains, labels = [], [], []
    for i, (sid, st, ln, semi, gain, extra) in enumerate(r["layers"]):
        f = 2 ** (semi / 12)
        src = f"{SRC}/{sid}.wav" if os.path.exists(f"{SRC}/{sid}.wav") else f"{SRC}/{sid}.mp3"
        ins += ["-ss", str(st), "-t", str(ln / f + 0.05), "-i", src]
        flt = f"[{i}:a]aformat=channel_layouts=mono,aresample=44100"
        if semi: flt += f",asetrate={44100*f:.0f},aresample=44100"
        if extra: flt += "," + extra
        flt += f",volume={gain}dB[l{i}]"
        chains.append(flt); labels.append(f"[l{i}]")
    n = len(labels)
    mix = "".join(labels) + (f"amix=inputs={n}:normalize=0" if n > 1 else "anull")
    fade_st = r["len"] * 0.7
    graph = ";".join(chains) + f";{mix},atrim=0:{r['len']},afade=t=in:d=0.004,afade=t=out:st={fade_st:.2f}:d={r['len']-fade_st:.2f}[m]"
    tmp = f"{OUT}/{name}.tmp.wav"
    p = run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *ins, "-filter_complex", graph, "-map", "[m]", "-ac", "1", "-ar", "44100", tmp])
    if p.returncode: print(name, "FAILED", p.stderr[-300:]); continue
    mx = float(re.search(r"max_volume: ([-\d.]+)", run(["ffmpeg","-hide_banner","-i",tmp,"-af","volumedetect","-f","null","-"]).stderr).group(1))
    run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", tmp, "-af", f"volume={-1.0 - mx:.2f}dB", "-c:a", "pcm_s16le", f"{OUT}/{name}.wav"])
    os.remove(tmp)
    if name not in ("bullet_flyby_ricochet", "lee_enfield_bolt", "mob_volley_distant"):
        import wave, array
        w = wave.open(f"{OUT}/{name}.wav"); fr = w.getframerate(); a = array.array("h", w.readframes(w.getnframes())); w.close()
        pk = max(abs(x) for x in a); i = next(k for k, x in enumerate(a) if abs(x) > 0.5 * pk)
        cut = max(0, i - int(0.005 * fr))
        if cut > int(0.01 * fr):
            w = wave.open(f"{OUT}/{name}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(fr); w.writeframes(a[cut:].tobytes()); w.close()
            print(f"   trimmed {cut / fr:.2f}s of lead-in")
    print(f"{name:30s} {r['len']:.1f}s peak {mx:+.1f} dB -> -1 dB")
json.dump(R, open(f"{OUT}/recipes.json", "w"), indent=1)
