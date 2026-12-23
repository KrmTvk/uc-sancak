// ELDORIA 1.10.0: yakındaki eşya ayrıntılı, uzaktaki sade çizilir; gölgeyi hep sade hâli düşürür.
// Sade hâli olan modelin paketteki adı "<ad>_u" ile biter (tools/pazar2.py, tools/esya2.py).
const { R, assets } = window.eldoria;
const T = R.THREE, F = R.field;
const YAKIN = 15.5; // kameradan bu uzaklığa (m) kadar ayrıntılı

const eskiKur = F.build;
F.build = function () {
  for (const s of this.sets.values()) for (const q of s.sade ? [...s.sade, ...s.golge] : []) q.removeFromParent(), q.dispose();
  eskiKur.call(this);
  for (const [r, t] of this.sets) {
    const ad = r.split("|")[0], sade = assets.models[ad + "_u"]?.parts, asil = assets.models[ad].parts;
    if (!sade) continue;
    const ag = (p) => {
      const c = new T.InstancedMesh(p.geometry, t.meshes[asil.findIndex((q) => !q.glow === !p.glow && !q.yap === !p.yap)].material, t.items.length);
      c.instanceColor = new T.InstancedBufferAttribute(new Float32Array(t.items.length * 3).fill(1), 3);
      c.frustumCulled = c.castShadow = false;
      c.receiveShadow = !p.glow;
      c.count = c.near = 0;
      R.scene.add(c);
      return c;
    };
    t.sade = sade.map(ag);
    t.golge = t.items[0].detail ? [] : sade.filter((p) => !p.glow).map((p) => {
      const c = ag(p);
      c.castShadow = true;
      c.onBeforeShadow = () => (c.count = c.near);
      c.onAfterShadow = () => (c.count = 0);
      return c;
    });
    for (const m of t.meshes) m.castShadow = false;
  }
};

const koy = (L, i, h) => {
  for (const y of L) {
    const k = y.instanceColor.array;
    h.m.toArray(y.instanceMatrix.array, i * 16);
    k[i * 3] = k[i * 3 + 1] = k[i * 3 + 2] = h.tint;
  }
};
const bitir = (L, n, near = 0) => {
  for (const h of L) (h.count = n), (h.near = near), (h.visible = n + near > 0), (h.instanceMatrix.needsUpdate = h.instanceColor.needsUpdate = true);
};
const kure = new T.Sphere(), goz = new T.Frustum(), mat = new T.Matrix4();
F.update = function (cam, t) {
  if ((this.stale && this.build(), !this.dirty && t - this.at < 0.12)) return;
  this.at = t;
  this.dirty = false;
  this.drawn = 0;
  goz.setFromProjectionMatrix(mat.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse));
  const p = cam.position, s = this.detail ** 2, a = R.look.focus;
  for (const o of this.sets.values()) {
    let l = 0, c = 0, u = 0, g = 0;
    for (const h of o.items) {
      if (h.hidden) continue;
      const dx = h.x - p.x, dz = h.z - p.z, m = dx * dx + dz * dz;
      if (h.detail && m > s) continue;
      if (m < 7 && !h.solid && m < (h.r * 0.5 + 0.9) ** 2) continue;
      if (m > 44100 && h.r < 12) continue;
      kure.center.set(h.x, h.y + h.r * 0.5, h.z);
      kure.radius = h.r + 3;
      const yk = (h.x - a.x) ** 2 + (h.z - a.z) ** 2 < (26 + h.r) ** 2, gor = goz.intersectsSphere(kure);
      if (!yk && !gor) continue;
      if (o.sade) {
        if (yk) koy(o.golge, g++, h);
        if (!gor) continue;
        if (m < (YAKIN + h.r) ** 2) koy(o.meshes, l++, h);
        else koy(o.sade, u++, h);
        continue;
      }
      let S = l;
      if (yk && c < l) {
        for (const y of o.meshes) y.instanceMatrix.array.copyWithin(l * 16, c * 16, c * 16 + 16), y.instanceColor.array.copyWithin(l * 3, c * 3, c * 3 + 3);
        S = c;
      }
      koy(o.meshes, S, h);
      l++;
      if (yk) c++;
    }
    this.drawn += l + u;
    bitir(o.meshes, l, o.sade ? 0 : c);
    if (o.sade) bitir(o.sade, u), bitir(o.golge, 0, g);
  }
};
