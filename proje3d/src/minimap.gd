class_name MiniMap
extends Control
## Kameraya göre dönen küçük harita (yukarısı = kameranın baktığı yön)

var h: Hud
const VIEW := 44.0      # haritada gösterilen yarıçap (m)

func w2m(p: Vector2) -> Vector2:
	return (p + Vector2(Land.HALF, Land.HALF)) / (Land.HALF * 2.0)

func _draw() -> void:
	var g := h.g
	if g == null or not g.started or h.map_tex == null:
		return
	var s := size
	var c := s / 2.0
	var px := s.x / (VIEW * 2.0)        # metre başına piksel
	var pp := g.ppos()
	var fwd := g.rig.fwd2()
	var rot := -PI / 2.0 - atan2(fwd.y, fwd.x)
	draw_rect(Rect2(Vector2.ZERO, s), Color(.08, .1, .07))
	draw_set_transform(c, rot)
	var full := Land.HALF * 2.0 * px
	draw_texture_rect(h.map_tex, Rect2(-(pp + Vector2(Land.HALF, Land.HALF)) * px, Vector2(full, full)), false)
	# canavarlar, köylüler
	for m in g.mobs:
		if m.dead:
			continue
		var d: Vector2 = (m.pos - pp) * px
		if absf(d.x) > s.x or absf(d.y) > s.y:
			continue
		var col := Color(.45, .8, 1) if m.def.get("passive", false) else (Color(1, .55, .1) if m.def.get("boss", false) else Color(.95, .25, .2))
		draw_circle(d, 2.6 if not m.def.get("boss", false) else 4.0, col)
	for n in g.npcs:
		var d: Vector2 = (n.p - pp) * px
		if absf(d.x) < s.x and absf(d.y) < s.y:
			draw_circle(d, 3.0, Color(1, .85, .2) if g.npc_mark(n) != "" else Color(1, .95, .7))
	if g.mob_alive(g.P.tgt):
		var d: Vector2 = (g.mobs[g.P.tgt].pos - pp) * px
		draw_arc(d, 5.0, 0, TAU, 16, Color.WHITE, 1.5)
	var goal = g.quest_goal()
	if goal != null:
		var gd: Vector2 = (goal - pp) * px
		var lim := s.x * .5 - 8.0
		var k2 := maxf(absf(gd.rotated(rot).x), absf(gd.rotated(rot).y))
		if k2 > lim:
			gd *= lim / k2
		draw_circle(gd, 5.5, Color(0, 0, 0, .7))
		draw_circle(gd, 4.0, Color(1, .85, .2))
	# kuzey işareti
	var nn := Vector2(0, -1) * (s.x * .42)
	draw_set_transform(c, 0)
	var nrot := nn.rotated(rot)
	draw_circle(nrot, 8, Color(0, 0, 0, .6))
	draw_string(Hud.font_b(), nrot + Vector2(-8, 4), "K", HORIZONTAL_ALIGNMENT_CENTER, 16, 11, Color(1, .85, .5))
	# oyuncu oku (kameraya göre)
	var py: float = g.pnode.rotation.y
	var pdir := Vector2(sin(py), cos(py)).rotated(rot)
	var side := Vector2(-pdir.y, pdir.x)
	draw_colored_polygon(PackedVector2Array([pdir * 7.0, -pdir * 4.0 + side * 5.0, -pdir * 2.0, -pdir * 4.0 - side * 5.0]), Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0)
	draw_rect(Rect2(Vector2.ZERO, s), Color(.91, .78, .47), false, 2.5)
	draw_rect(Rect2(Vector2(2, 2), s - Vector2(4, 4)), Color(0, 0, 0, .5), false, 1.0)
