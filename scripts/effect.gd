extends Node2D
const SpellSprites = preload("res://scripts/spell_sprites.gd")
## Lightweight spell VFX, all generated with Godot draw functions.
var kind := "impact"
var duration := 0.42
var age := 0.0
var radius := 90.0
var facing := Vector2.RIGHT
var tint := Color("ff9c47")
var spell_visual: AnimatedSprite2D

func configure(effect_kind: String, at: Vector2, effect_radius: float = 90.0, aim: Vector2 = Vector2.RIGHT) -> void:
	kind = effect_kind
	position = at
	radius = effect_radius
	facing = aim.normalized()
	match kind:
		"hands": duration = 0.48
		"meteor_mark": duration = 0.72
		"meteor_blast": duration = 0.84
		"cast_circle": duration = 0.48
		"slam": duration = 0.58
		"dash": duration = 0.32
		"death": duration = 0.42
		_: duration = 0.33

func _ready() -> void:
	var sheet_name := ""
	match kind:
		"hands": sheet_name = "hands"
		"meteor_mark", "cast_circle": sheet_name = "rune"
		"meteor_blast": sheet_name = "meteor"
	if sheet_name.is_empty():
		return
	var speed: float = float(SpellSprites.COUNTS.get(sheet_name, 8)) / duration
	spell_visual = SpellSprites.build(sheet_name, speed, false)
	if kind == "hands":
		spell_visual.scale = Vector2.ONE * (radius / 240.0)
		spell_visual.rotation = facing.angle()
		spell_visual.position = facing * (radius * 0.48)
		spell_visual.z_index = 7
	elif kind == "meteor_blast":
		spell_visual.scale = Vector2.ONE * (radius / 170.0)
		spell_visual.z_index = 8
	elif kind == "meteor_mark":
		spell_visual.scale = Vector2.ONE * (radius / 175.0)
		spell_visual.z_index = 3
	else:
		spell_visual.scale = Vector2.ONE * 0.30
		spell_visual.z_index = 2
	add_child(spell_visual)

func _process(delta: float) -> void:
	age += delta
	if age >= duration:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	if kind in ["hands", "meteor_mark", "meteor_blast", "cast_circle"]:
		return
	var t := age / duration
	var fading := 1.0 - t
	match kind:
		"meteor_mark":
			draw_circle(Vector2.ZERO, radius, Color(0.96, 0.23, 0.08, 0.10 + 0.14 * t))
			draw_arc(Vector2.ZERO, radius * (0.75 + 0.25 * t), 0, TAU, 72, Color(1, 0.44, 0.16, 0.45 + t * 0.55), 5)
			draw_line(Vector2(-radius, 0), Vector2(radius, 0), Color(1, 0.3, 0.1, 0.4), 2)
			draw_line(Vector2(0, -radius), Vector2(0, radius), Color(1, 0.3, 0.1, 0.4), 2)
		"meteor_blast":
			draw_circle(Vector2.ZERO, radius * (0.35 + t * 0.65), Color(1, 0.33, 0.09, 0.28 * fading))
			draw_arc(Vector2.ZERO, radius * t, 0, TAU, 84, Color(1, 0.84, 0.40, fading), 13.0 * fading + 2.0)
			for i in range(12):
				var theta := i * TAU / 12.0
				var v := Vector2.from_angle(theta)
				draw_circle(v * radius * (0.25 + t * 0.9), 9.0 * fading, Color(1, 0.5, 0.12, fading))
		"hands":
			for side in [-1, 1]:
				var normal: Vector2 = Vector2(-facing.y, facing.x)
				var center: Vector2 = facing * (radius * (0.65 + 0.15 * t)) + normal * float(side) * 44.0
				draw_circle(center, 42.0 * fading + 10.0, Color(1, 0.25, 0.08, 0.16 * fading))
				draw_circle(center, 23.0 * fading + 9.0, Color(1, 0.47, 0.17, 0.65 * fading))
				for finger in range(3):
					var offset := normal * float(finger - 1) * 16.0
					draw_line(center + offset, center + facing * (42.0 + finger * 9.0) + offset, Color(1, 0.82, 0.28, fading), 8.0 * fading + 1)
		"slam":
			draw_circle(Vector2.ZERO, radius * t, Color(0.9, 0.25, 0.21, 0.13 * fading))
			draw_arc(Vector2.ZERO, radius * t, 0, TAU, 90, Color(0.97, 0.36, 0.28, fading), 11 * fading + 1)
		"dash":
			draw_arc(Vector2.ZERO, 22 + t * 45, 0, TAU, 48, Color(0.25, 0.85, 1.0, 0.6 * fading), 4 * fading + 1)
		"death":
			for i in range(8):
				var v := Vector2.from_angle(i * TAU / 8.0 + 0.3)
				draw_rect(Rect2(v * radius * t, Vector2(8 * fading + 1, 8 * fading + 1)), Color(1, 0.62, 0.29, fading))
		"hit":
			draw_arc(Vector2.ZERO, 8 + radius * t, 0, TAU, 28, Color(1, 0.86, 0.55, fading), 4.0 * fading + 1)
