# Reshape the plain stock head into a face (before decimation). Y is forward.
G = lambda d, s: math.exp(-(d / s) ** 2)
def bump(v, cx, cz, sx, sz, amp, only_front=True):
    if only_front and v.co.y < 0.0: return 0.0
    return amp * G(v.co.x - cx, sx) * G(v.co.z - cz, sz)
for v in head_ob.data.vertices:
    p = v.co
    if p.z < 1.55: continue
    dy = 0.0
    dy += bump(v, 0, 1.652, .011, .026, .020)            # nose bridge and body
    dy += bump(v, 0, 1.630, .014, .010, .012)            # nose tip
    for s in (-1, 1):
        dy += bump(v, s*.016, 1.632, .008, .008, .004)   # nostril wings
        dy += bump(v, s*.030, 1.667, .016, .009, -.007)  # eye sockets
        dy += bump(v, s*.048, 1.648, .014, .012, .005)   # cheekbones
        dy += bump(v, s*.040, 1.620, .016, .012, -.004)  # cheek hollows
    dy += bump(v, 0, 1.685, .050, .008, .009)            # brow ridge
    dy += bump(v, 0, 1.606, .026, .007, .005)            # lips
    dy += bump(v, 0, 1.597, .022, .003, -.003)           # mouth line
    dy += bump(v, 0, 1.579, .024, .012, .012)            # chin
    dx = 0.0
    for s in (-1, 1):
        if p.x * s > 0:
            dx += s * .016 * G(abs(p.x) - .074, .020) * G(p.y + .005, .018) * G(p.z - 1.656, .018)   # ears
    v.co.y += dy; v.co.x += dx
print("head sculpted")
