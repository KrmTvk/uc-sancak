// ELDORIA 0.6.0 görünümünün kod gerektiren parçaları: hava, sancak düğmeleri, giriş ekranında uçan Vorath.
import { yontem, Icon, Show } from "./yenilikler.js";
import { dunyaPuruz } from "./insan.js";
const { U, E } = window.eldoria;

/* Hava daha ağır: sis koyu, güneş alçak ve sıcak, gölgeler derin. */
for (const [i, [sis, gok, yer, gunes]] of [
  [[0.56, 0.3, 0.2], [0.6, 0.46, 0.5], [0.42, 0.26, 0.19], [1, 0.72, 0.46]],
  [[0.46, 0.5, 0.62], [0.6, 0.68, 0.86], [0.44, 0.47, 0.56], [1, 0.82, 0.68]],
  [[0.36, 0.28, 0.46], [0.62, 0.56, 0.82], [0.36, 0.32, 0.46], [1, 0.76, 0.8]],
  [[0.48, 0.32, 0.26], [0.58, 0.5, 0.56], [0.38, 0.29, 0.25], [1, 0.74, 0.52]],
].entries()) {
  const m = E.Atmosphere.moods[i];
  m.Fog = new U.Color(...sis);
  m.Sky = new U.Color(...gok);
  m.Ground = new U.Color(...yer);
  m.Sun = new U.Color(...gunes);
}

yontem(E.FrontScreens, "Create", function (eski, cevrimici) {
  eski(cevrimici);
  this.body.el.querySelectorAll(".flag").forEach((b, i) => {
    const f = this.data.Factions.a[i];
    b.prepend(Icon(this.data.Skills.get_Item(f.Power).Icon, "flag-ikon").el);
  });
});

/* Savaş sayacı arena mücadelesinin yazısıyla çakışmasın. */
yontem(E.Hud, "War", function (eski, s) {
  eski(s);
  if (this.$sinama) Show(this.war, false);
});

/* Giriş ekranı: kalenin ardından Vorath geçer. */
const KANAT = ["wing1L", "wing1R", "wing2L", "wing2R", "wing3L", "wing3R"];
const BACAK = ["fupL", "fupR", "bupL", "bupR"];
let islendi = 0;
yontem(E.GameRoot, "IdleCamera", function (eski, dt) {
  eski(dt);
  if (islendi < 3) {
    islendi++;
    dunyaPuruz();
  }
  if (this.Front.Creating && this.preview && !U.$dead(this.preview)) {
    if (!this.preview.$vitrin) {
      this.preview.$vitrin = true;
      this.preview.GetComponentInChildren(U.Renderer).$vitrin?.();
    }
    if (U.Screen.height > U.Screen.width) {
      // Dik ekranda kahraman panelin üstünü doldursun
      const ev = this.Data.Zone.Home(this.Front.PreviewFaction);
      const c = E.Vec2.FromYaw(ev.SpawnYaw + 180);
      const h = new E.Vec2().$ctor(c.Z, -c.X);
      const yer = (m, g, y) => new U.Vector3(ev.Center.X + h.X * m + c.X * g, y, ev.Center.Z + h.Z * m + c.Z * g);
      const d = yer(Math.sin(U.Time.unscaledTime * 0.4) * 0.35, 8.1, 1.62);
      this.rig.transform.SetPositionAndRotation(d, U.Quaternion.LookRotation(U.Vector3.op_Subtraction(yer(0, 4, 0.42), d)));
    }
  }
  const acik = this.Front.page === "start" && !this.Session;
  if (!acik) {
    if (this.$ejder) {
      U.Object.Destroy(this.$ejder.v.gameObject);
      this.$ejder = null;
    }
    return;
  }
  if (!this.$ejder) {
    const v = E.Art.Spawn("dragon", this.transform).GetComponent(E.EntityVisual);
    v.Setup(1, 3, new U.Color(0.5, 0.42, 0.42));
    const o = v.gameObject.$o;
    const al = (ad) => {
      const k = o.getObjectByName(ad);
      return k && [k, k.quaternion.clone()];
    };
    this.$ejder = { v, kanat: KANAT.map(al), bacak: BACAK.map(al) };
  }
  const { v, kanat, bacak } = this.$ejder;
  const n = U.Time.unscaledTime;
  const sira = Math.trunc(n / 11) % 3;
  const ev = this.Data.Zone.Home(sira);
  const ileri = E.Vec2.FromYaw(ev.SpawnYaw + 180);
  const yan = new E.Vec2().$ctor(ileri.Z, -ileri.X);
  const t = (n / 11) % 1;
  const x = 46 - t * 96;
  const z = -52 - Math.sin(t * Math.PI) * 8;
  const y = 25 + Math.sin(t * Math.PI) * 7 + Math.sin(n * 2.4) * 0.8;
  v.player?.Play("Idle", true, false, 1);
  v.player?.Update(dt);
  v.transform.position = new U.Vector3(ev.Center.X + yan.X * x + ileri.X * z, y, ev.Center.Z + yan.Z * x + ileri.Z * z);
  v.transform.rotation = U.Quaternion.Euler(-6 + t * 10, E.Vec2.op_Multiply(yan, -1).Yaw, Math.sin(n * 1.2) * 5);
  // Kanat vuruşu: kökten uca doğru gecikir
  kanat.forEach((k, i) => {
    if (!k) return;
    const yon = i % 2 ? -1 : 1;
    const kat = i >> 1;
    k[0].quaternion.copy(k[1]);
    k[0].rotateZ(yon * Math.sin(n * 4.2 - kat * 0.75) * (kat ? 0.32 : 0.62));
  });
  bacak.forEach((k) => {
    if (!k) return;
    k[0].quaternion.copy(k[1]);
    k[0].rotateX(1.0);
  });
});
