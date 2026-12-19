extends Control

## Procedural comic-book HD panel renderer for the cinema sequences.
## Each panel_id draws a bold inked cyberpunk illustration with live motion
## (rain, scarf in the wind, speedlines, scanner sweep) inspired by NES Ninja Gaiden.
## When you later add real PNG artwork, CutscenePlayer can swap in a Texture2D instead!

var panel_id: String = "city_skyline"
var _time: float = 0.0
var _rain_drops: Array[Vector3] = []


func _ready() -> void:
	# Pre-generate deterministic rain streaks (x_norm, y_norm, speed).
	var rng := RandomNumberGenerator.new()
	rng.seed = 42077
	for _i in 65:
		_rain_drops.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.65, 1.35)))


func set_panel(new_panel_id: String) -> void:
	panel_id = new_panel_id
	_time = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var s := size
	if s.x <= 0.0 or s.y <= 0.0:
		return

	match panel_id:
		"city_skyline":
			_draw_city_skyline(s)
		"hero_closeup":
			_draw_hero_closeup(s)
		"drone_alert":
			_draw_drone_alert(s)
		"act_title":
			_draw_act_title(s, "ACT I", "NEON FALL", Color(0.15, 0.92, 1.0))
		"outro_escape":
			_draw_outro_escape(s)
		"act_complete":
			_draw_act_title(s, "ACT I CLEAR", "SIGNAL BREACHED", Color(1.0, 0.82, 0.2))
		_:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.06, 0.07, 0.12))


func _draw_city_skyline(s: Vector2) -> void:
	# Deep cyberpunk night sky with magenta horizon glow.
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.04, 0.12))
	draw_rect(Rect2(0, s.y * 0.45, s.x, s.y * 0.55), Color(0.14, 0.05, 0.22, 0.7))
	draw_rect(Rect2(0, s.y * 0.68, s.x, s.y * 0.32), Color(0.32, 0.07, 0.32, 0.55))

	# Giant neon moon / orbital halo.
	var moon_pos := Vector2(s.x * 0.74, s.y * 0.28)
	draw_circle(moon_pos, 118.0, Color(0.95, 0.2, 0.55, 0.16))
	draw_circle(moon_pos, 82.0, Color(0.98, 0.32, 0.58, 0.88))
	draw_arc(moon_pos, 82.0, 0.0, TAU, 48, Color(0.04, 0.03, 0.08), 5.0)
	# Retro synthwave horizontal cuts across the moon.
	for i in 4:
		var cut_y := moon_pos.y + 18.0 + i * 16.0
		draw_rect(Rect2(moon_pos.x - 90.0, cut_y, 180.0, 4.0 + i * 1.4), Color(0.09, 0.04, 0.17))

	# Distant spires (inked silhouettes).
	var towers := [
		Rect2(0.03, 0.34, 0.11, 0.66),
		Rect2(0.15, 0.24, 0.09, 0.76),
		Rect2(0.25, 0.42, 0.12, 0.58),
		Rect2(0.39, 0.16, 0.10, 0.84),
		Rect2(0.51, 0.36, 0.13, 0.64),
		Rect2(0.66, 0.44, 0.11, 0.56),
		Rect2(0.79, 0.22, 0.12, 0.78),
		Rect2(0.92, 0.38, 0.09, 0.62),
	]
	for idx in towers.size():
		var t: Rect2 = towers[idx]
		var r := Rect2(t.position.x * s.x, t.position.y * s.y, t.size.x * s.x, t.size.y * s.y)
		draw_rect(r, Color(0.04, 0.05, 0.10))
		var rim_color := Color(0.18, 0.9, 1.0, 0.85) if idx % 2 == 0 else Color(1.0, 0.22, 0.58, 0.85)
		draw_line(Vector2(r.position.x, r.position.y), Vector2(r.position.x, r.end.y), rim_color, 3.0)
		draw_rect(r, Color(0.01, 0.01, 0.03), false, 4.0)
		# Glowing skyscraper windows.
		for row in 7:
			for col in 3:
				if (idx + row * 3 + col) % 3 == 0:
					var wx := r.position.x + 12.0 + col * (r.size.x * 0.26)
					var wy := r.position.y + 18.0 + row * 28.0
					if wy + 10.0 < s.y:
						draw_rect(Rect2(wx, wy, 14.0, 8.0), rim_color * Color(1, 1, 1, 0.65))

	# Foreground rooftop ledge + lone cyber-ninja silhouette perched on left.
	var roof := PackedVector2Array([
		Vector2(0, s.y * 0.78),
		Vector2(s.x * 0.34, s.y * 0.78),
		Vector2(s.x * 0.39, s.y),
		Vector2(0, s.y),
	])
	draw_colored_polygon(roof, Color(0.02, 0.02, 0.05))
	draw_line(Vector2(0, s.y * 0.78), Vector2(s.x * 0.34, s.y * 0.78), Color(0.2, 0.95, 1.0), 4.0)

	# Tiny heroic silhouette with animated crimson scarf.
	var hx := s.x * 0.24
	var hy := s.y * 0.78
	var wave := sin(_time * 7.0) * 8.0
	var scarf := PackedVector2Array([
		Vector2(hx - 6, hy - 54),
		Vector2(hx - 54, hy - 62 + wave),
		Vector2(hx - 82, hy - 48 - wave * 0.7),
		Vector2(hx - 48, hy - 46 + wave * 0.5),
		Vector2(hx - 4, hy - 44),
	])
	draw_colored_polygon(scarf, Color(0.95, 0.16, 0.32))
	draw_rect(Rect2(hx - 12, hy - 64, 24, 64), Color(0.02, 0.02, 0.05))
	draw_line(Vector2(hx + 2, hy - 56), Vector2(hx + 14, hy - 56), Color(0.2, 0.96, 1.0), 4.0)

	_draw_rain(s, Color(0.55, 0.9, 1.0, 0.32))
	_draw_halftone_corner(s)


func _draw_hero_closeup(s: Vector2) -> void:
	# Dramatic split comic background with electric cyan speedlines.
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.07, 0.15))
	var slash_bg := PackedVector2Array([
		Vector2(0, 0),
		Vector2(s.x * 0.62, 0),
		Vector2(s.x * 0.44, s.y),
		Vector2(0, s.y),
	])
	draw_colored_polygon(slash_bg, Color(0.09, 0.16, 0.30))
	draw_line(Vector2(s.x * 0.62, 0), Vector2(s.x * 0.44, s.y), Color(0.15, 0.95, 1.0), 6.0)

	# Animated comic speedlines.
	for i in 18:
		var y := (float(i) / 18.0) * s.y
		var offset := fmod(_time * 520.0 + i * 97.0, s.x)
		draw_line(Vector2(offset - 160.0, y), Vector2(offset + 110.0, y), Color(0.25, 0.92, 1.0, 0.22), 3.0)

	var cx := s.x * 0.52
	var cy := s.y * 0.54
	var wind := sin(_time * 9.0) * 14.0

	# Billowing crimson scarf behind Kai.
	var scarf := PackedVector2Array([
		Vector2(cx - 40, cy + 55),
		Vector2(cx - 260, cy + 15 + wind),
		Vector2(cx - 410, cy + 75 - wind * 0.8),
		Vector2(cx - 230, cy + 120 + wind * 0.5),
		Vector2(cx - 10, cy + 125),
	])
	draw_colored_polygon(scarf, Color(0.92, 0.14, 0.30))
	draw_polyline(scarf, Color(0.02, 0.02, 0.05), 6.0, true)

	# Shoulders & armored collar.
	var shoulders := PackedVector2Array([
		Vector2(cx - 190, s.y),
		Vector2(cx - 140, cy + 90),
		Vector2(cx + 155, cy + 95),
		Vector2(cx + 215, s.y),
	])
	draw_colored_polygon(shoulders, Color(0.07, 0.09, 0.16))
	draw_polyline(shoulders, Color(0.01, 0.01, 0.03), 6.0, true)

	# Head / helmet silhouette with bold comic ink outline.
	var head := PackedVector2Array([
		Vector2(cx - 88, cy - 125),
		Vector2(cx + 76, cy - 135),
		Vector2(cx + 108, cy - 35),
		Vector2(cx + 84, cy + 88),
		Vector2(cx - 58, cy + 96),
		Vector2(cx - 105, cy - 12),
	])
	draw_colored_polygon(head, Color(0.10, 0.13, 0.22))
	draw_polyline(head, Color(0.01, 0.01, 0.03), 7.0, true)

	# Lower face mask plate.
	var mask := PackedVector2Array([
		Vector2(cx - 95, cy + 6),
		Vector2(cx + 98, cy - 6),
		Vector2(cx + 82, cy + 86),
		Vector2(cx - 56, cy + 94),
	])
	draw_colored_polygon(mask, Color(0.05, 0.06, 0.11))
	draw_polyline(mask, Color(0.01, 0.01, 0.03), 5.0, true)

	# Glowing cyan cyber-visor with scanning gleam!
	var visor := PackedVector2Array([
		Vector2(cx - 86, cy - 42),
		Vector2(cx + 100, cy - 52),
		Vector2(cx + 95, cy - 10),
		Vector2(cx - 78, cy - 2),
	])
	draw_colored_polygon(visor, Color(0.14, 0.94, 1.0))
	draw_polyline(visor, Color(0.01, 0.01, 0.03), 6.0, true)

	# Animated glint sweeping across visor.
	var glint_x := lerpf(cx - 70.0, cx + 85.0, fmod(_time * 0.9, 1.0))
	draw_line(Vector2(glint_x - 16.0, cy - 48), Vector2(glint_x + 10.0, cy - 4), Color(1, 1, 1, 0.85), 10.0)

	# Glowing plasma katana hilt peeking over shoulder.
	draw_line(Vector2(cx + 115, cy - 115), Vector2(cx + 195, cy - 210), Color(0.2, 0.95, 1.0), 8.0)
	draw_line(Vector2(cx + 115, cy - 115), Vector2(cx + 195, cy - 210), Color(1, 1, 1, 0.7), 3.0)

	_draw_rain(s, Color(0.7, 0.95, 1.0, 0.25))


func _draw_drone_alert(s: Vector2) -> void:
	# High-contrast crimson alarm comic panel.
	var pulse := 0.5 + 0.5 * sin(_time * 10.0)
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.16 + pulse * 0.08, 0.03, 0.07))

	# Dramatic radial comic burst lines from center.
	var center := s * 0.5
	for i in 24:
		var angle := (float(i) / 24.0) * TAU + _time * 0.15
		var p1 := center + Vector2.from_angle(angle) * 140.0
		var p2 := center + Vector2.from_angle(angle) * 820.0
		draw_line(p1, p2, Color(1.0, 0.18, 0.30, 0.28), 6.0)

	# Three menacing Helios security drones in formation.
	var positions := [
		Vector2(s.x * 0.28, s.y * 0.44),
		Vector2(s.x * 0.52, s.y * 0.50),
		Vector2(s.x * 0.75, s.y * 0.42),
	]
	var scales := [0.85, 1.25, 0.85]
	for idx in positions.size():
		var p: Vector2 = positions[idx] + Vector2(0, sin(_time * 4.5 + idx * 1.4) * 10.0)
		var sc: float = scales[idx]
		# Drone hex hull
		var hull := PackedVector2Array([
			p + Vector2(-74, 0) * sc,
			p + Vector2(-38, -42) * sc,
			p + Vector2(38, -42) * sc,
			p + Vector2(74, 0) * sc,
			p + Vector2(38, 42) * sc,
			p + Vector2(-38, 42) * sc,
		])
		draw_colored_polygon(hull, Color(0.10, 0.10, 0.14))
		draw_polyline(hull, Color(0.01, 0.01, 0.02), 6.0 * sc, true)
		# Red targeting eye
		draw_circle(p, 24.0 * sc, Color(1.0, 0.12, 0.24, 0.35 + pulse * 0.35))
		draw_circle(p, 14.0 * sc, Color(1.0, 0.22, 0.32))
		draw_circle(p, 5.0 * sc, Color(1.0, 0.92, 0.92))

	# Comic HUD targeting reticle overlay.
	var ret_r := 115.0 + sin(_time * 6.0) * 6.0
	draw_arc(center, ret_r, 0.0, TAU, 48, Color(1.0, 0.85, 0.2, 0.8), 3.0)
	draw_line(center + Vector2(-ret_r - 24, 0), center + Vector2(-ret_r + 16, 0), Color(1.0, 0.85, 0.2), 4.0)
	draw_line(center + Vector2(ret_r - 16, 0), center + Vector2(ret_r + 24, 0), Color(1.0, 0.85, 0.2), 4.0)
	draw_line(center + Vector2(0, -ret_r - 24), center + Vector2(0, -ret_r + 16), Color(1.0, 0.85, 0.2), 4.0)
	draw_line(center + Vector2(0, ret_r - 16), center + Vector2(0, ret_r + 24), Color(1.0, 0.85, 0.2), 4.0)


func _draw_act_title(s: Vector2, act_text: String, subtitle: String, accent: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.04, 0.08))

	# Dramatic diagonal blade slash across the screen.
	var slash := PackedVector2Array([
		Vector2(0, s.y * 0.62),
		Vector2(s.x, s.y * 0.24),
		Vector2(s.x, s.y * 0.42),
		Vector2(0, s.y * 0.80),
	])
	draw_colored_polygon(slash, accent * Color(1, 1, 1, 0.2))
	draw_line(Vector2(0, s.y * 0.62), Vector2(s.x, s.y * 0.24), accent, 5.0)
	draw_line(Vector2(0, s.y * 0.80), Vector2(s.x, s.y * 0.42), Color(1.0, 0.22, 0.55), 4.0)

	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(0, s.y * 0.44), act_text, HORIZONTAL_ALIGNMENT_CENTER, s.x, 32, Color(1.0, 0.85, 0.25))
		draw_string(font, Vector2(4, s.y * 0.59 + 4), subtitle, HORIZONTAL_ALIGNMENT_CENTER, s.x, 72, Color(0.01, 0.01, 0.03))
		draw_string(font, Vector2(0, s.y * 0.59), subtitle, HORIZONTAL_ALIGNMENT_CENTER, s.x, 72, Color(0.96, 0.98, 1.0))


func _draw_outro_escape(s: Vector2) -> void:
	# Sunrise breaking over the neon megacity as the beacon activates.
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.06, 0.08, 0.20))
	draw_rect(Rect2(0, s.y * 0.52, s.x, s.y * 0.48), Color(0.12, 0.34, 0.48, 0.65))
	draw_rect(Rect2(0, s.y * 0.72, s.x, s.y * 0.28), Color(0.98, 0.65, 0.22, 0.38))

	# Vertical extraction beam shooting into the clouds.
	var beam_x := s.x * 0.5
	var pulse := 18.0 + sin(_time * 8.0) * 6.0
	draw_rect(Rect2(beam_x - pulse * 2.2, 0, pulse * 4.4, s.y), Color(0.18, 0.95, 1.0, 0.18))
	draw_rect(Rect2(beam_x - pulse, 0, pulse * 2.0, s.y), Color(0.45, 0.98, 1.0, 0.65))
	draw_rect(Rect2(beam_x - 6.0, 0, 12.0, s.y), Color(1, 1, 1, 0.9))

	# Rooftop edge silhouette.
	draw_rect(Rect2(0, s.y * 0.80, s.x, s.y * 0.20), Color(0.03, 0.04, 0.08))
	draw_line(Vector2(0, s.y * 0.80), Vector2(s.x, s.y * 0.80), Color(0.2, 0.95, 1.0), 4.0)


func _draw_rain(s: Vector2, color: Color) -> void:
	for drop in _rain_drops:
		var x := fmod(drop.x * s.x - _time * 180.0 * drop.z + s.x * 4.0, s.x)
		var y := fmod(drop.y * s.y + _time * 620.0 * drop.z, s.y)
		draw_line(Vector2(x, y), Vector2(x - 10.0, y + 32.0), color, 2.0)


func _draw_halftone_corner(s: Vector2) -> void:
	# Subtle comic halftone dot texture along the top edge.
	for row in 3:
		for col in 24:
			var dx := 24.0 + col * (s.x / 24.0)
			var dy := 14.0 + row * 14.0
			draw_circle(Vector2(dx, dy), 3.2 - row * 0.8, Color(0.01, 0.01, 0.03, 0.45))
