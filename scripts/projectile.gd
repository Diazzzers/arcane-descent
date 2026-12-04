extends Node2D
const SpellSprites = preload("res://scripts/spell_sprites.gd")
## Small manual-hit projectile. No physics bodies required for spells.
var hostile := false
var direction := Vector2.RIGHT
var travel_speed := 650.0
var damage := 17.0
var hit_radius := 11.0
var life_left := 1.8
var ignite := false
var owner_node: Node2D
var time_passed := 0.0
var fire_visual: AnimatedSprite2D

func configure(is_hostile: bool, start_point: Vector2, travel_dir: Vector2, power: float, size: float, apply_burn: bool, source: Node2D) -> void:
	hostile = is_hostile
	position = start_point
	direction = travel_dir.normalized()
	damage = power
	hit_radius = size
	ignite = apply_burn
	owner_node = source
	travel_speed = 330.0 if hostile else 670.0
	life_left = 4.0 if hostile else 1.45

func _ready() -> void:
	add_to_group("projectiles")
	if not hostile:
		fire_visual = SpellSprites.build("fireball", 25.0, false)
		fire_visual.scale = Vector2.ONE * (0.16 + hit_radius * 0.004)
		fire_visual.position = -direction * 18.0
		fire_visual.rotation = direction.angle()
		fire_visual.z_index = 5
		add_child(fire_visual)

func _physics_process(delta: float) -> void:
	position += direction * travel_speed * delta
	life_left -= delta
	time_passed += delta
	if life_left <= 0.0 or position.x < 295 or position.x > 2310 or position.y < 315 or position.y > 1670:
		queue_free()
		return
	if hostile:
		for candidate in get_tree().get_nodes_in_group("player"):
			var actor = candidate
			if not actor.control_enabled:
				continue
			if global_position.distance_squared_to(actor.global_position) <= pow(hit_radius + 17.0, 2):
				actor.take_damage(damage, direction)
				queue_free()
				return
	else:
		for candidate in get_tree().get_nodes_in_group("enemies"):
			var actor = candidate
			if not is_instance_valid(actor) or actor.hp <= 0:
				continue
			if global_position.distance_squared_to(actor.global_position) <= pow(hit_radius + actor.radius, 2):
				actor.take_damage(damage, direction, ignite)
				queue_free()
				return
	queue_redraw()

func _draw() -> void:
	if not hostile and fire_visual != null:
		return
	var hue := Color("bb76f9") if hostile else Color("fc7b30")
	draw_circle(-direction * 14, hit_radius * 0.8, Color(hue.r, hue.g, hue.b, 0.15))
	draw_circle(-direction * 8, hit_radius * 0.75, hue.darkened(0.30))
	draw_circle(Vector2.ZERO, hit_radius, hue)
	draw_circle(Vector2(-2, -2), hit_radius * 0.55, Color("fff3b5") if not hostile else Color("e8caff"))
	draw_line(-direction * 13, direction * 9, Color(hue.r, hue.g, hue.b, 0.50), 2.5)
