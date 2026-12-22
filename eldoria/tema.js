// ELDORIA görünümünün kod gerektiren parçaları: hava, sancak düğmeleri.
import { yontem, Icon, Show } from "./yenilikler.js";
const { U, E } = window.eldoria;

/* Gündüz: gök mavi, güneş sıcak; her ülkenin havası kendine göre. */
for (const [i, [sis, gok, yer, gunes, yakin, uzak]] of [
  [[0.76, 0.81, 0.83], [0.58, 0.66, 0.78], [0.5, 0.46, 0.37], [1, 0.9, 0.74], 48, 390],
  [[0.77, 0.84, 0.9], [0.56, 0.66, 0.82], [0.5, 0.55, 0.62], [0.97, 0.91, 0.81], 45, 370],
  [[0.63, 0.65, 0.73], [0.54, 0.58, 0.72], [0.4, 0.4, 0.44], [0.95, 0.87, 0.82], 36, 320],
  [[0.77, 0.81, 0.82], [0.58, 0.66, 0.77], [0.49, 0.46, 0.38], [1, 0.9, 0.75], 48, 390],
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
