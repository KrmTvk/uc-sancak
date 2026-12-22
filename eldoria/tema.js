// ELDORIA görünümünün kod gerektiren parçaları: hava, sancak düğmeleri.
import { yontem, Icon, Show } from "./yenilikler.js";
const { U, E } = window.eldoria;

/* Gündüz: gök mavi, güneş sıcak; her ülkenin havası kendine göre. */
for (const [i, [sis, gok, yer, gunes, yakin, uzak]] of [
  [[0.79, 0.88, 0.94], [0.66, 0.78, 0.97], [0.6, 0.57, 0.46], [1, 0.93, 0.8], 60, 420],
  [[0.8, 0.88, 0.97], [0.62, 0.74, 0.95], [0.54, 0.6, 0.72], [0.96, 0.9, 0.8], 55, 400],
  [[0.74, 0.74, 0.93], [0.7, 0.72, 0.98], [0.5, 0.5, 0.62], [1, 0.9, 0.92], 45, 360],
  [[0.8, 0.87, 0.9], [0.68, 0.78, 0.94], [0.58, 0.56, 0.48], [1, 0.93, 0.82], 60, 420],
].entries()) {
  const m = E.Atmosphere.moods[i];
  m.Fog = new U.Color(...sis);
  m.Sky = new U.Color(...gok);
  m.Ground = new U.Color(...yer);
  m.Sun = new U.Color(...gunes);
  m.Near = yakin;
  m.Far = uzak;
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
