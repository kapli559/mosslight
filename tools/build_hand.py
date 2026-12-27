"""The player's hand. UV.x = part (0 palm and arm, 1-4 fingers, 5 thumb), UV.y = place along the finger (0 knuckle, 1 and 2 joints, 3 tip); joints go to hand.json.
Right hand, palm down (-Y), fingers to -Z, thumb to -X, sizes in metres."""
import json
from pathlib import Path
import numpy as np
from meshkit import Mesh, loft, tube, noise3, isosurface, write_glb
from build_props import sd_caps, smin, mix, sstep
A = Path(__file__).resolve().parent.parent / "game/assets"
FING = [((-.031, .000, -.044), (-.17, -.02, -1), (.044, .026, .022), .0103), ((-.009, .003, -.050), (-.04, 0, -1), (.049, .030, .023), .0106), ((.013, .001, -.045), (.11, 0, -1), (.045, .028, .022), .0100), ((.033, -.004, -.034), (.27, -.02, -1), (.035, .020, .020), .0088)]
TH = [np.array(p) for p in ((-.022, -.010, .030), (-.050, -.017, .000), (-.069, -.021, -.031), (-.080, -.023, -.056))]; TR = [.0150, .0125, .0112, .0092]

def build():
    c = .00165; lo = np.array((-.10, -.045, -.165)); hi = np.array((.075, .035, .125)); g = np.stack(np.meshgrid(*[np.arange(a, b, c) for a, b in zip(lo, hi)], indexing="ij"), -1)
    chains = []
    for k, (o, d, L, r) in enumerate(FING):
        d = np.array(d, float); d /= np.linalg.norm(d); p = [np.array(o)]
        for l in L: p.append(p[-1] + d * l)
        chains.append((p, [r * 1.05, r * .95, r * .86, r * .74]))
    chains.append((TH, TR)); ds = []
    for p, r in chains:
        d = np.min([sd_caps(g, p[i], p[i + 1], r[i], r[i + 1]) for i in range(3)], 0)
        for i in (1, 2): d = smin(d, np.linalg.norm(g - (p[i] + (0, .0012, 0)), axis=-1) - r[i] * 1.06, .004)  # knuckles
        ds.append(d)
    d = ds[0]
    for x in ds[1:4]: d = smin(d, x, .0035)
    w = np.array((0, -.001, .055)); palm = None
    for k, (p, r) in enumerate(chains[:4]):
        s = sd_caps(g, w + ((k - 1.5) * .011, .002, 0), p[0], .014, .0128); palm = s if palm is None else smin(palm, s, .012)
    palm = smin(palm, sd_caps(g, (-.016, -.010, .040), (-.034, -.012, -.004), .0165, .0125), .014); palm = smin(palm, sd_caps(g, (.022, -.009, .038), (.032, -.009, -.012), .0145, .0115), .012)  # ball of the thumb, outer edge
    arm = smin(sd_caps(g, (-.011, 0, .05), (-.013, -.002, .135), .0185, .021), sd_caps(g, (.011, 0, .05), (.013, -.002, .135), .0185, .021), .012)
    d = smin(d, palm, .009); d = smin(d, arm, .016); d = smin(d, ds[4], .014)
    for p, r in chains[:4]: d = smin(d, np.linalg.norm(g - (p[0] + (0, .0045, 0)), axis=-1) - .0082, .007)  # big knuckles
    for p, r in chains[:4]:
        a = p[0] + np.array((0, .0112, .006)); d = smin(d, sd_caps(g, a, np.array((a[0] * .3, .0135, .05)), .0022, .0016), .005)  # tendons
    m = isosurface(d, lo, c); keep = (m.P[m.F][:, :, 2] < .121).all(1); m.F = m.F[keep]; P = m.P
    # fine skin: folds over the joints and across the palm
    N = m.normals(); disp = .0003 * noise3(P * 160, 3); part = np.zeros(len(P)); t = np.zeros(len(P)); dist = []; ts = []
    for p, r in chains:
        q = np.array(p); best = np.full(len(P), 9.); tt = np.zeros(len(P))
        for i in range(3):
            ab = q[i + 1] - q[i]; h = ((P - q[i]) @ ab) / (ab @ ab); hh = np.clip(h, -1.2 if i == 0 else 0, 1); e = np.linalg.norm(P - q[i] - np.clip(h, 0, 1)[:, None] * ab, axis=1) - r[i]; b = e < best; best[b] = e[b]; tt[b] = i + hh[b]
        dist.append(best); ts.append(tt)
        for i, amt in ((1, .0009), (2, .0006)):
            ax = (q[i + 1] - q[i]) / np.linalg.norm(q[i + 1] - q[i]); z = (P - q[i]) @ ax; near = np.linalg.norm(P - q[i], axis=1) < r[i] * 1.9; disp -= near * amt * np.exp(-(z / .0045) ** 2) * (.45 + .55 * np.cos(z * 3200)) * np.clip(np.abs(N[:, 1]) * 1.4, 0, 1)
    dist = np.array(dist); ts = np.array(ts); k = dist.argmin(0); part = k + 1.; t = ts[k, np.arange(len(P))]
    for z0, sl in ((-.018, .25), (.004, -.35)): disp -= .0011 * np.exp(-((P[:, 2] - z0 - sl * P[:, 0]) / .0016) ** 2) * (N[:, 1] < -.4) * (P[:, 2] < .03) * (np.abs(P[:, 0]) < .04)
    m.P = P + N * disp[:, None]
    # colour: pale palm, pink knuckles and tips, nails
    n1 = noise3(P * 60, 5); n2 = noise3(P * 260, 6); col = mix((.80, .53, .41), (.70, .43, .32), .5 + .7 * n1); col = mix(col, (.90, .64, .53), np.clip(-N[:, 1], 0, 1) * .6 * (P[:, 2] < .06)); pink = np.zeros(len(P)); nail = np.zeros(len(P))
    for j, (p, r) in enumerate(chains):
        for i, amt in ((0, .35), (1, .55), (2, .45), (3, .7)): pink = np.maximum(pink, amt * np.exp(-(np.linalg.norm(P - p[i] - (0, .004, 0), axis=1) / (r[i] * 1.2)) ** 2) * (i == 3 or 1) * (.3 + .7 * np.clip(N[:, 1] + (i == 3), 0, 1)))
        ax = (p[3] - p[2]) / np.linalg.norm(p[3] - p[2]); up = np.array((-.45, .85, .1)) if j == 4 else np.array((0, 1., 0)); up -= ax * (up @ ax); up /= np.linalg.norm(up); sd = np.cross(ax, up); q = P - p[3]; u = (q @ sd) / (r[3] * .80); v = (q @ ax + r[3] * .15) / (r[3] * 1.05); e = np.sqrt(np.abs(u) ** 2.6 + np.abs(v) ** 2.6 + 1e-9) ** (2 / 2.6)
        nail = np.maximum(nail, sstep(1.04, .92, e) * (N @ up > .15) * (dist[j] < .006)); rim = np.exp(-((e - 1.03) / .09) ** 2) * (N @ up > .1) * (dist[j] < .006); m.P -= N * (rim * .0006)[:, None]; col = mix(col, (.62, .36, .28), rim * .5)
    col = mix(col, (.86, .42, .34), pink * .75) * (1 + .10 * n2)[:, None]; col = mix(col, (.93, .72, .64), nail)
    dirt = np.clip(noise3(P * 45, 9) * 1.5 - .35, 0, 1) * .45; col = mix(col, (.30, .22, .13), dirt * (1 - nail))
    m.C[:, :3] = col; m.C[:, 3] = 1; m.UV[:, 0] = part; m.UV[:, 1] = t; m.UV2[:, 0] = .52 - .3 * nail; m.UV2[:, 1] = 1  # UV2.y: 1 = skin
    # clothes: bark-fibre wrap round the wrist, moss cloth sleeve, two cords, a leaf cuff
    def ring(z0, z1, r, n, colr, amp=.03, q=46, f=60): return loft([(0, -.002 - max(0, z - .12) * .12, z) for z in np.linspace(z0, z1, 6)], [(r0 * 1.25, r0) for r0 in np.linspace(r, r * n, 6)], 40, smooth=q, shape=lambda t, a: 1 + amp * np.sin(t * f + 1.5 * np.sin(a)) + amp * .5 * np.sin(a * 7 + t * 23), color=lambda p: np.array(colr) * (1 + .35 * noise3(p * 130, 4)[:, None] + .15 * np.sin(p[:, 2:3] * 2600)), cap=False)
    S = ring(.078, .118, .0245, 1.06, (.47, .37, .22), .035, 40, 34).tag(rough=.95)
    S += ring(.108, .80, .0285, 3.0, (.17, .23, .12), .03, 150, 74).tag(rough=.98)
    for z in (.122, .134): S += tube([(np.cos(a) * .0375, np.sin(a) * .0305 - .003, z + .003 * np.sin(a * 2)) for a in np.linspace(0, 2 * np.pi, 17)], .0022, 7, 60, (.55, .42, .22)).tag(rough=.8)
    for i in range(7):
        a = i / 7 * 2 * np.pi + .2; u = np.linspace(0, 1, 9); v = np.linspace(-1, 1, 7); U, V = np.meshgrid(u, v, indexing="ij"); wdt = .017 * np.sin(np.pi * (U * .82 + .12)) ** .8; an = a + V * wdt / .033; rr = .0325 + .012 * U ** 1.6 + .0025 * np.abs(V); z = .150 - .062 * U
        Q = np.stack([np.cos(an) * rr * 1.2, np.sin(an) * rr - .003, z], -1).reshape(-1, 3); idx = np.arange(8)[:, None] * 7 + np.arange(6)[None]; idx = idx.ravel(); F = np.vstack([np.stack([idx, idx + 7, idx + 1], 1), np.stack([idx + 1, idx + 7, idx + 8], 1)]); C = np.ones((63, 4)); vv = V.ravel(); C[:, :3] = mix((.20, .36, .10), (.46, .58, .20), np.exp(-(vv / .12) ** 2) + .25 * np.abs(np.sin(U.ravel() * 14 + np.abs(vv) * 4))); S += Mesh(Q, F, C).tag(rough=.45)
    S.UV[:] = 0; S.UV2[:, 1] = 0; m = m + S
    write_glb(A / "models/hand.glb", {"hand2": m})
    j = {"piv": [], "axis": []}
    for i, (p, r) in enumerate(chains):
        for q in range(3): j["piv"].append([round(float(v), 5) for v in p[q]])
        d = p[1] - p[0]; d = d / np.linalg.norm(d); ax = np.cross((0, 1., 0), d) if i < 4 else np.cross((-.5, .8, .2), p[2] - p[1]); j["axis"].append([round(float(v), 5) for v in ax / np.linalg.norm(ax)])
    json.dump(j, open(A / "hand.json", "w")); assert np.isfinite(m.P).all(); print("hand", len(m.F), "tris")

if __name__ == "__main__": build()
